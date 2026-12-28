--!strict
-- BuildBoardController: the builder board beside the Tools board, Model-Agent's board (Spa/BoardProp; the plain slab
-- when the model is missing) with one prompt per build on its rows. The player walks up and taps a prompt; BuildService checks and starts the build. A running build's
-- prompt shows its countdown, and a built one's prompt goes away. Nothing opens by itself.
-- Behind the LiveFlags switch `builds`.
-- With `longBuildOffer` on as well, a running build of an hour or more gets a bell prompt, "Tell me when it's
-- done": only a tap on it asks Roblox for the notification opt-in prompt (#38). A player Roblox would not ask sees
-- "Ready in 8 h. Come back to see it!" on the board instead. What happened goes to the server as ReportOptIn.
-- With `finishNow` on as well, a running build's prompt reads "Finish now for 35 Robux" (the product's price on
-- Roblox) once its product exists, or "Finish now with your saved finish" when a saved credit covers it; never under
-- 15 s left. It is held for half a second, then asks the server (RequestFinish), which opens Roblox's purchase prompt;
-- waiting stays free.
-- With `menuOnly` and `buildWindow` on, the Build prompts go: builds are started in the Build window (MenuRules,
-- issue 1028). A running build keeps its own prompt (its countdown, and Finish now), and the bell stays.
--
--   BuildBoardController.finished:Connect(fn)  fn(id) when a build finishes (also one that finished while away),
--                                              for the celebration effects and the builder panel
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoardProp = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("BoardProp"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellPillRules = require(Shared:WaitForChild("BellPillRules"))
local BoardFadeRules = require(Shared:WaitForChild("BoardFadeRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MenuRules = require(Shared:WaitForChild("MenuRules"))
local NotifyRules = require(Shared:WaitForChild("NotifyRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Signal = require(Shared:WaitForChild("Signal"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))

local FLAG = "builds"
local BELL_FLAG = "longBuildOffer"
local SPEC: BoardProp.Spec = {
	asset = "CleanACat_Prop_BuildBoard",
	title = "Builds",
	placeholder = "PH_BuildBoard",
	size = Vector3.new(4, 5, 0.4),
	color = Color3.fromRGB(120, 150, 190),
}

local BuildBoardController = {}

BuildBoardController.finished = Signal.new() :: Signal.Signal<string>

local board: BoardProp.Board? = nil
local prompts: { [string]: ProximityPrompt } = {}
local connections: { RBXScriptConnection } = {}
local ticker: thread? = nil
local builds: { [string]: BuildRules.Build } = {}
local built: { [string]: boolean } = {}
local credits: { [string]: number } = {} -- Finish now credits by tier, as the server last sent them
local finishing: { [string]: string } = {} -- id -> slot of a build whose prompt is a Finish now right now
local clockOffset = 0 -- server os.time() minus local os.time(), so countdowns use the server's clock
local bell: ProximityPrompt? = nil
local comeBack: BillboardGui? = nil
local canOptIn: boolean? = nil -- Roblox would show the opt-in prompt; checked once, before any ask
local askedFor: { [number]: boolean } = {} -- builds (by end time) the bell was tapped for: it never asks twice
local toldCannot = false -- cannot_prompt reported this session

local function away(): boolean
	return LiveFlags.isOn(SpaLayout.TIDY_FLAG) and MenuRules.build(LiveFlags.isOn)
end

local function countdown(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	local h = s // 3600
	local m = (s % 3600) // 60
	return if h > 0
		then string.format("%d:%02d:%02d", h, m, s % 60)
		else string.format("%d:%02d", m, s % 60)
end

-- The running long build that finishes last, or nil.
local function longRunning(now: number): BuildRules.Build?
	local found: BuildRules.Build? = nil
	for _, build in builds do
		local current = found
		if
			NotifyRules.isLong(build.item)
			and build.endsAt > now
			and (current == nil or build.endsAt > current.endsAt)
		then
			found = build
		end
	end
	return found
end

local function refreshBell(now: number)
	local prompt = bell
	local label = comeBack
	if prompt == nil or label == nil then
		return
	end
	-- (pillBell, issue 1837) the bell is on the build's pill in the Build window then, and this one stands down
	-- (buildInstant, issue 4734) builds take no time: no bell and no "Ready in 8 h"
	local long = if LiveFlags.isOn(BELL_FLAG)
			and not BellPillRules.active(LiveFlags.isOn)
			and not BuildRules.allNow(LiveFlags.isOn)
		then longRunning(now)
		else nil
	-- (notifyReal, issue 3052) no bell where the server cannot send the message it promises
	local offered = NotifyRules.bellOffered(
		LiveFlags.isOn(NotifyRules.REAL_FLAG),
		ReplicatedStorage:GetAttribute(NotifyRules.READY_ATTRIBUTE)
	)
	prompt.Enabled = long ~= nil and canOptIn == true and not askedFor[long.endsAt] and offered
	-- (boardFade) off while the board is see-through: a BillboardGui cannot fade, so it would sit solid over the view
	local made = board
	local faded = made ~= nil and made.root:GetAttribute(BoardFadeRules.FADED_ATTRIBUTE) == true
	label.Enabled = long ~= nil and canOptIn == false and not faded
	if long and canOptIn == false then
		local text = label:FindFirstChildOfClass("TextLabel")
		if text then
			(text :: TextLabel).Text = NotifyRules.comeBackText(long.endsAt - now)
		end
		if not toldCannot then
			toldCannot = true
			Remotes.event("ReportOptIn"):FireServer("cannot_prompt")
		end
	end
end

-- The Finish now line for a build with `left` seconds to go, or nil when there is none to show.
local function finishText(left: number): string?
	-- (finishPill, issue 1755) the offer is on the build's pill in the Build window then, not on a world prompt
	if not LiveFlags.isOn(FinishRules.FLAG) or FinishPillRules.active(LiveFlags.isOn) then
		return nil
	end
	local tier = FinishRules.tier(left, LiveFlags.isOn)
	if tier == nil then
		return nil
	end
	if FinishRules.creditFor(credits, tier) then
		return PlainWordsRules.now("Finish now with your saved finish")
	end
	local key = FinishRules.TIERS[tier].key
	local price = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
	if Products.id(key) == nil or type(price) ~= "number" then
		return nil
	end
	return `Finish now for {price} Robux`
end

-- Whether `item` could be started now as far as the board knows (the server checks again): its first build done and
-- its slot free, or under tubBuilds no build at all running (one builder; with the Second Builder pass, just its own
-- slot free). Coins are left to the server's notice, so
-- the price still shows. With boardKeys on, the rest of the board's pills are hidden, so the few left never crowd.
local function startable(item: BuildRules.Item): boolean
	if not LiveFlags.isOn(BoardProp.KEYS_FLAG) then
		return true
	end
	if item.requires and not built[item.requires] then
		return false
	end
	-- (spaTiers) a later section's build waits for the spa's tier
	if item.tier and SpaTierRules.tier(built) < item.tier then
		return false
	end
	local second = Players.LocalPlayer:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "SecondBuilder")
		== true
	-- (anyTwoBuilds) the same rule the server uses: with the pass a second build of any kind can start
	return BuildRules.blocker(builds, item.slot, LiveFlags.isOn, if second then 2 else 1) == nil
end

local function refreshPrompts()
	local now = os.time() + clockOffset
	refreshBell(now)
	table.clear(finishing)
	local inMenu = MenuRules.build(LiveFlags.isOn)
	-- (finishPill, issue 1755; Derek: "don't use bubbles like this aroudn the shop it adds bloat") with builds started
	-- in the window, a running build has no prompt at all: its countdown and Finish now are on its pill there
	-- (buildInstant, issue 4734) nor when builds take no time: one still running is built by the server in a moment
	local quiet = (inMenu and FinishPillRules.active(LiveFlags.isOn))
		or BuildRules.allNow(LiveFlags.isOn)
	for id, prompt in prompts do
		local item = BuildRules.item(id, LiveFlags.isOn) :: BuildRules.Item
		-- (anyTwoBuilds) its build wherever it runs: its own slot or the Second Builder's
		local running, runningSlot = BuildRules.buildOf(builds, id)
		local mine = running ~= nil
		-- built, or (issue 574) its slot busy or its first build missing: one pill fewer
		if built[id] or not (mine or (startable(item) and not inMenu)) or (mine and quiet) then
			prompt.Enabled = false
		elseif running and mine then
			prompt.Enabled = true
			local finish = finishText(running.endsAt - now)
			prompt.HoldDuration = if finish then FinishRules.HOLD_SECONDS else 0
			if finish then
				finishing[id] = runningSlot or item.slot
				prompt.ActionText = finish
				prompt.ObjectText = `{item.name}, {countdown(running.endsAt - now)} left`
			else
				prompt.ActionText = `Building {item.name}`
				prompt.ObjectText = countdown(running.endsAt - now)
			end
		else
			prompt.Enabled = true
			prompt.ActionText = `Build {item.name}`
			-- (buildInstant, issue 4733) a build that takes no time shows only its price
			prompt.ObjectText = if item.seconds > 0
				then `{item.price} coins, {countdown(item.seconds)}`
				else `{item.price} coins`
		end
	end
end

local function onBuilds(rawBuilds: unknown, rawBuilt: unknown, rawNow: unknown, rawCredits: unknown)
	builds = BuildRules.cleanBuilds(rawBuilds)
	credits = FinishRules.cleanCredits(rawCredits)
	table.clear(built)
	if type(rawBuilt) == "table" then
		for _, id in rawBuilt :: { unknown } do
			if type(id) == "string" and BuildRules.ITEMS[id] then
				built[id] = true
			end
		end
	end
	if type(rawNow) == "number" and rawNow == rawNow then
		clockOffset = rawNow - os.time()
	end
	refreshPrompts()
end

local function enable()
	if board then
		return
	end
	local offered = BuildRules.boardOffered(LiveFlags.isOn)
	local made = BoardProp.make(SPEC, SpaLayout.spot("SpotBuilder"), #offered)
	for index, id in offered do
		local spot = made.rows[index]
		local prompt = Instance.new("ProximityPrompt")
		BoardProp.rowKeys(prompt, index)
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = BuildRules.PROMPT_REACH
		prompt.RequiresLineOfSight = false
		prompt.Parent = spot
		prompts[id] = prompt
		table.insert(
			connections,
			prompt.Triggered:Connect(function()
				local slot = finishing[id]
				if slot then
					Remotes.event("RequestFinish"):FireServer(slot)
				else
					Remotes.event("RequestBuild"):FireServer(id)
				end
			end)
		)
	end
	-- The bell and the come back line, by the model's bell (at the slab's foot).
	local foot = made.bell
	local bellPrompt = Instance.new("ProximityPrompt")
	BoardProp.rowKeys(bellPrompt, #offered + 1)
	bellPrompt.ActionText = "Tell me when it's done"
	bellPrompt.HoldDuration = 0
	bellPrompt.MaxActivationDistance = BuildRules.PROMPT_REACH
	bellPrompt.RequiresLineOfSight = false
	bellPrompt.Enabled = false
	bellPrompt.Parent = foot
	bell = bellPrompt
	table.insert(
		connections,
		bellPrompt.Triggered:Connect(function()
			local long = longRunning(os.time() + clockOffset)
			if long == nil or askedFor[long.endsAt] then
				return
			end
			askedFor[long.endsAt] = true
			bellPrompt.Enabled = false
			-- Only this tap opens Roblox's prompt.
			if pcall(function()
				ExperienceNotificationService:PromptOptIn()
			end) then
				Remotes.event("ReportOptIn"):FireServer("shown")
			end
		end)
	)
	table.insert(
		connections,
		ExperienceNotificationService.OptInPromptClosed:Connect(function()
			-- (pillBell) BuildWindowController reports it while the bell is on the pill
			if not BellPillRules.active(LiveFlags.isOn) then
				Remotes.event("ReportOptIn"):FireServer("closed")
			end
		end)
	)
	local gui = Instance.new("BillboardGui")
	gui.Name = "ComeBack"
	gui.Size = UDim2.fromScale(5, 0.8) -- studs
	gui.StudsOffset = Vector3.new(0, 0, 0)
	gui.MaxDistance = 40
	gui.Enabled = false
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.FredokaOne
	text.TextColor3 = Color3.fromRGB(255, 255, 255)
	text.TextStrokeTransparency = 0.4
	text.Parent = gui
	gui.Adornee = foot
	gui.Parent = made.root
	comeBack = gui
	if canOptIn == nil then
		task.spawn(function()
			local ok, result = pcall(function()
				return ExperienceNotificationService:CanPromptOptInAsync()
			end)
			canOptIn = ok and result == true
		end)
	end
	refreshPrompts()
	-- (switch spaTidy, issue 1756, Derek 2026-12-04: "remove this random builds billboard its not needed") the
	-- board is made but not put in the world while builds are started in the Build window: no slab, no prompts and
	-- no bell, and everything else here (the builds' clock, the finished signal) goes on as before
	made.root.Parent = if away() then nil else Workspace
	board = made
	table.insert(
		connections,
		made.root:GetAttributeChangedSignal(BoardFadeRules.FADED_ATTRIBUTE):Connect(function()
			refreshBell(os.time() + clockOffset)
		end)
	)
	table.insert(connections, Remotes.event("Builds").OnClientEvent:Connect(onBuilds))
	table.insert(
		connections,
		Remotes.event("BuildFinished").OnClientEvent:Connect(function(rawId: unknown)
			if type(rawId) == "string" and BuildRules.ITEMS[rawId] then
				BuildBoardController.finished:Fire(rawId)
			end
		end)
	)
	-- The countdowns tick once a second.
	ticker = task.spawn(function()
		while true do
			task.wait(1)
			refreshPrompts()
		end
	end)
end

local function disable()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	if ticker then
		task.cancel(ticker)
		ticker = nil
	end
	table.clear(prompts)
	bell = nil
	comeBack = nil
	local made = board
	board = nil
	if made then
		made.root:Destroy()
	end
end

local function refresh()
	if LiveFlags.isOn(FLAG) then
		enable()
	else
		disable()
	end
end

function BuildBoardController.Init(_controllers: { [string]: any }) end

function BuildBoardController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG):Connect(refresh)
	-- An item's own switch (the Bubble Bath's, the Pawdicure's) changed: the board is drawn again with or without it.
	-- menuOnly or the Build window came or went: the Build prompts come or go
	for _, flag in
		{
			MenuRules.FLAG,
			MenuRules.BUILD_FLAG,
			FinishPillRules.FLAG,
			FinishPillRules.PIN_FLAG,
			BuildRules.ALL_NOW_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshPrompts)
	end
	-- spaTidy, or what it needs, came or went: the board leaves the world or comes back
	for _, flag in { SpaLayout.TIDY_FLAG, MenuRules.FLAG, MenuRules.BUILD_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				local made = board
				if made then
					made.root.Parent = if away() then nil else Workspace
				end
			end)
	end
	for _, itemFlag in BuildRules.itemFlags() do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. itemFlag)
			:Connect(function()
				disable()
				refresh()
			end)
	end
	-- The plot placed or taken away: the board moves to its spot.
	SpaLayout.changed(function()
		local made = board
		if made then
			BoardProp.moveTo(made, SpaLayout.spot("SpotBuilder"))
		end
	end)
	refresh()
end

return BuildBoardController
