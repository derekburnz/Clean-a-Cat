--!strict
-- BuildWindowController: the Build window (UI/BuildWindow, issue 751), behind the switch buildWindow. It keeps the
-- server's build state from the Builds remote (the same one the Builds board reads: the running builds, the built
-- ids, the server's time) and the Player attributes for tools (Tool_<id>) and the bow in use (BowTier), draws the rows
-- (BuildViewRules) and asks the server on a press: RequestBuild(id), RequestBuyTool(id) or RequestBuyBow(tier). The
-- server checks coins, order and slots and says why when it refuses (with buildWindow on it does not ask the player to
-- stand by the board). While the window shows, a running build's countdown redraws each second.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Passes = require(Shared:WaitForChild("Passes"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local BuildWindowController = {}

local player = Players.LocalPlayer
local builds: { [string]: BuildRules.Build } = {}
local built: { [string]: boolean } = {}
local clockOffset = 0
local ticking = false
-- (switch buildOrder, issue 1648) the build rows' places, taken when the window opens (cheapest first) and kept
-- while it shows, so no row moves under a finger; nil while it is closed
local order: { string }? = nil

local function owns(id: string): boolean
	return player:GetAttribute(ToolRules.ATTRIBUTE_PREFIX .. id) == true
end

local function draw()
	local builders = if player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "SecondBuilder") == true
		then 2
		else 1
	local bowTier = player:GetAttribute(BowRules.ATTRIBUTE)
	local rawCoins = player:GetAttribute(Wallet.ATTRIBUTE)
	local coins = if type(rawCoins) == "number" then rawCoins else 0
	local rows =
		BuildViewRules.builds(builds, built, os.time() + clockOffset, LiveFlags.isOn, builders)
	if LiveFlags.isOn(BuildViewRules.ORDER_FLAG) then
		local kept: { string }? = if UI.isOpen(BuildViewRules.WINDOW) then order else nil
		local places: { string } = kept or BuildViewRules.order(rows, LiveFlags.isOn)
		order = places
		rows = BuildViewRules.arrange(rows, places, LiveFlags.isOn)
	else
		order = nil
	end
	UI.setBuildOffer(BuildViewRules.busyOffer(rows, builders, LiveFlags.isOn))
	UI.setBuild(
		BuildViewRules.markShort(rows, coins),
		BuildViewRules.markShort(
			BuildViewRules.upgrades(
				LiveFlags.isOn,
				owns,
				if type(bowTier) == "string" then bowTier else nil
			),
			coins
		)
	)
end

local function anyRunning(): boolean
	return next(builds) ~= nil
end

-- While the window shows and a build runs, redraw each second for its countdown.
local function tick()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while UI.isOpen(BuildViewRules.WINDOW) and anyRunning() do
			draw()
			task.wait(1)
		end
		ticking = false
	end)
end

local function onBuilds(
	rawBuilds: unknown,
	rawBuilt: unknown,
	rawNow: unknown,
	_credits: unknown,
	rawReady: unknown
)
	builds = BuildRules.cleanBuilds(rawBuilds)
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
	draw()
	tick()
	-- the tracker pills (switch buildTrack, issue 1511): the item ids waiting for a tap come fifth
	local ready: { string } = {}
	if type(rawReady) == "table" then
		for _, id in rawReady :: { unknown } do
			if type(id) == "string" and BuildRules.ITEMS[id] and #ready < 8 then
				table.insert(ready, id)
			end
		end
	end
	UI.setBuildTrack(builds, clockOffset, ready)
end

-- A tracker pill tapped (switch buildTrack, issue 1511): a ready build asks the server to finish it (its item id), when
-- the server has that remote (Gameplay-Engineer's half of the issue); anything else opens the Build window.
local function onTrackTap(key: string, ready: boolean)
	if not LiveFlags.isOn(BuildTrackRules.FLAG) then
		return
	end
	local collect = if ready
		then Remotes.folder():FindFirstChild(BuildTrackRules.COLLECT_REMOTE)
		else nil
	if collect and collect:IsA("RemoteEvent") then
		collect:FireServer(key)
	else
		UI.open(BuildViewRules.WINDOW)
	end
end

function BuildWindowController.Init(_controllers: { [string]: any }) end

function BuildWindowController.Start()
	Remotes.event("Builds").OnClientEvent:Connect(onBuilds)
	UI.onBuildTrack(onTrackTap)
	UI.onBuildPress(function(kind: string, id: string)
		if not LiveFlags.isOn(BuildViewRules.FLAG) then
			return
		end
		if kind == "build" then
			Remotes.event("RequestBuild"):FireServer(id)
		elseif kind == "tool" then
			Remotes.event("RequestBuyTool"):FireServer(id)
		elseif kind == "bow" then
			Remotes.event("RequestBuyBow"):FireServer(id)
		end
	end)
	-- (busyOffer, issue 1741) See opens the Shop at the Second Builder pass; the Shop sells it, nothing is bought here
	UI.onBuildOffer(function()
		if not LiveFlags.isOn(BuildViewRules.BUSY_FLAG) then
			return
		end
		UI.open(ShopViewRules.WINDOW)
		UI.showShopInfo(BuildViewRules.BUSY_PASS)
	end)
	UI.onOpened(function(name: string)
		if name == BuildViewRules.WINDOW then
			order = nil -- (buildOrder) sorted again on each open
			draw()
			tick()
		end
	end)
	-- coins too, so a row turns green the moment the player can afford it (#825)
	local names =
		{ BowRules.ATTRIBUTE, Passes.ATTRIBUTE_PREFIX .. "SecondBuilder", Wallet.ATTRIBUTE }
	for _, id in ToolRules.IDS do
		table.insert(names, ToolRules.ATTRIBUTE_PREFIX .. id)
	end
	for _, name in names do
		player:GetAttributeChangedSignal(name):Connect(draw)
	end
	local flags =
		{ BuildViewRules.FLAG, BuildViewRules.BUSY_FLAG, BowRules.FLAG, "toolsBoard", "builds" }
	for _, flag in BuildRules.itemFlags() do
		table.insert(flags, flag)
	end
	for _, flag in flags do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(draw)
	end
	draw()
end

return BuildWindowController
