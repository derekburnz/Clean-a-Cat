--!strict
-- BuildWindowController: the Build window (UI/BuildWindow, issue 751), behind the switch buildWindow. It keeps the
-- server's build state from the Builds remote (the same one the Builds board reads: the running builds, the built
-- ids, the server's time) and the Player attributes for tools (Tool_<id>) and the bow in use (BowTier), draws the rows
-- (BuildViewRules) and asks the server on a press: RequestBuild(id), RequestBuyTool(id) or RequestBuyBow(tier). The
-- server checks coins, order and slots and says why when it refuses (with buildWindow on it does not ask the player to
-- stand by the board). While the window shows, a running build's countdown redraws each second.
-- With finishPill on (issue 1755, FinishPillRules): a running build's pill in the window carries Finish now. This
-- controller gives the pill its offer (the saved finishes the server sent, Roblox's price for the tier), asks the
-- server on a press (RequestFinish(slot); the server checks again and opens Roblox's purchase prompt) and tells it
-- once a build that the player saw a priced offer (ReportFinishSeen).
-- With pillBell on (issue 1837, BellPillRules): the pill of the long build that finishes last carries the bell that
-- the Builds board had. This controller asks Roblox once whether the player can be asked at all, tells the pill
-- which slot wears the bell, opens Roblox's opt-in prompt only on the player's own press (once a build) and sends
-- the same ReportOptIn reports as the board did.
-- With helperTabs on (issue 2218): the Helpers window's Your tub tab is drawn from the same rows (HelperTabRules.view),
-- so its button always agrees with the Build window's Tub look row, and its press takes the same path as a Build press.
local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellPillRules = require(Shared:WaitForChild("BellPillRules"))
local BowRules = require(Shared:WaitForChild("BowRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildTrackRules = require(Shared:WaitForChild("BuildTrackRules"))
local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local DayRules = require(Shared:WaitForChild("DayRules"))
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local HelperTabRules = require(Shared:WaitForChild("HelperTabRules"))
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local NotifyRules = require(Shared:WaitForChild("NotifyRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local Products = require(Shared:WaitForChild("Products"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local SpaRarerRules = require(Shared:WaitForChild("SpaRarerRules"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local Wallet = require(Shared:WaitForChild("Wallet"))

local DeviceWords = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("DeviceWords"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local BuildWindowController = {}

local player = Players.LocalPlayer
local builds: { [string]: BuildRules.Build } = {}
local built: { [string]: boolean } = {}
local clockOffset = 0
local ticking = false
-- (buildTrack, issue 1957) the ids of the builds whose time is up and that wait for a tap on their pill: the rows
-- need them too, or a build already paid for shows its price again
local readyNow: { [string]: boolean } = {}
-- (switch buildOrder, issue 1648) the build rows' places, taken when the window opens (cheapest first) and kept
-- while it shows, so no row moves under a finger; nil while it is closed
local order: { string }? = nil
local upgradeOrder: { string }? = nil -- (buildStepOrder, issue 2497) the same for the Upgrades rows
local credits: { [string]: number } = {} -- (finishPill) the saved finishes by tier, as the server last sent them
local seenOffers: { [string]: boolean } = {} -- (finishPill) builds ("slot:endsAt") whose priced offer was reported
-- (pillBell) what the bell knows: whether Roblox would show the opt-in prompt (asked once, nil until it answers),
-- the builds whose bell was pressed (BellPillRules.key) and whether cannot_prompt was reported this session
local bell = {
	canAsk = nil :: boolean?,
	checking = false,
	asked = {} :: { [string]: boolean },
	toldCannot = false,
}

local function owns(id: string): boolean
	return player:GetAttribute(ToolRules.ATTRIBUTE_PREFIX .. id) == true
end

local busyIds: { [string]: boolean } = {} -- (busyRows) the build rows whose tap offers the second builder
local haveState = false -- (helperTabs) the server's Builds state came at least once -- (busyRows) the build rows whose tap offers the second builder

-- (busyOffer, busyBuy) The Second Builder offer: the pass's own purchase prompt, or the Shop at its card.
local function offerBuilder()
	if LiveFlags.isOn(BuildViewRules.BUSY_BUY_FLAG) then
		Remotes.event("RequestPass"):FireServer(BuildViewRules.BUSY_PASS)
		return
	end
	UI.open(ShopViewRules.WINDOW)
	UI.showShopInfo(BuildViewRules.BUSY_PASS)
end

local function draw()
	local builders = if player:GetAttribute(Passes.ATTRIBUTE_PREFIX .. "SecondBuilder") == true
		then 2
		else 1
	local bowTier = player:GetAttribute(BowRules.ATTRIBUTE)
	local rawCoins = player:GetAttribute(Wallet.ATTRIBUTE)
	local coins = if type(rawCoins) == "number" then rawCoins else 0
	local rows = BuildViewRules.builds(
		builds,
		built,
		os.time() + clockOffset,
		LiveFlags.isOn,
		builders,
		readyNow
	)
	-- (deviceWords, issue 3265) a ready row's "Tap to finish" reads Press on a controller and Click with a mouse
	for _, row in rows do
		row.say = DeviceWords.say(row.say)
		if row.tier ~= nil and row.kind == "build" then
			-- (spaRarer, issue 5218) the cats the level brings, with the chances the server rolls once it stands
			row.brings = SpaRarerRules.brings(
				row.tier,
				player:GetAttribute(CatRules.TIER_ATTRIBUTE),
				CatRules.cleanRarer(player:GetAttribute(CatRules.RARER_ATTRIBUTE)),
				DayRules.rush(
					ReplicatedStorage:GetAttribute(DayRules.ATTRIBUTE),
					ReplicatedStorage:GetAttribute(CatRules.RUSH_ATTRIBUTE)
				),
				LiveFlags.isOn
			)
		end
	end
	local stepped = LiveFlags.isOn(BuildViewRules.STEP_FLAG)
	if stepped or LiveFlags.isOn(BuildViewRules.ORDER_FLAG) then
		local kept: { string }? = if UI.isOpen(BuildViewRules.WINDOW) then order else nil
		local places: { string } = kept or BuildViewRules.order(rows, LiveFlags.isOn)
		order = places
		rows = BuildViewRules.arrange(rows, places, LiveFlags.isOn)
	else
		order = nil
	end
	busyIds = {}
	for _, row in rows do
		if row.busy then
			busyIds[row.id] = true
		end
	end
	UI.setBuildOffer(BuildViewRules.busyOffer(rows, builders, LiveFlags.isOn))
	-- (helperTabs) the Your tub tab, from the same rows once they know the coins; nil until the server's state came
	local shortRows = BuildViewRules.markShort(rows, coins)
	UI.setHelperTub(
		if HelperTabRules.shows(LiveFlags.isOn) and haveState
			then HelperTabRules.view(
				shortRows,
				built,
				builds,
				readyNow,
				os.time() + clockOffset,
				LiveFlags.isOn
			)
			else nil
	)
	UI.setBuildOld(BuildViewRules.oldBuilds(built, LiveFlags.isOn))
	local upgrades = BuildViewRules.upgrades(
		LiveFlags.isOn,
		owns,
		if type(bowTier) == "string" then bowTier else nil
	)
	if stepped then
		-- (buildStepOrder) the next buy first, owned last, kept in place while the window shows
		local kept: { string }? = if UI.isOpen(BuildViewRules.WINDOW) then upgradeOrder else nil
		local places: { string } = kept or BuildViewRules.order(upgrades, LiveFlags.isOn)
		upgradeOrder = places
		upgrades = BuildViewRules.arrange(upgrades, places, LiveFlags.isOn)
	else
		upgradeOrder = nil
	end
	UI.setBuild(shortRows, BuildViewRules.markShort(upgrades, coins))
end

-- (finishPill) Roblox's price for a product key, as the server published it; nil while the product has none.
local function priceOf(key: string): number?
	local price = ReplicatedStorage:GetAttribute(Products.PRICE_PREFIX .. key)
	return if Products.id(key) ~= nil and type(price) == "number" then price else nil
end

-- (finishPill) The offer on the pill of the build in `slot`; the first time the window shows a priced one, the
-- server hears of it (skip_offer_seen, once a build).
local function finishOffer(slot: string, left: number): FinishPillRules.Offer?
	local offer = FinishPillRules.offer(slot, left, credits, priceOf, LiveFlags.isOn)
	local build = builds[slot]
	if offer and not offer.credit and build and UI.isOpen(BuildViewRules.WINDOW) then
		local key = `{slot}:{build.endsAt}`
		if not seenOffers[key] then
			seenOffers[key] = true
			Remotes.event(FinishPillRules.SEEN_REMOTE):FireServer(slot)
		end
	end
	return offer
end

-- (pillBell) The slot whose pill wears the bell. The first long build seen with the switches on asks Roblox, once
-- a session, whether this player can be asked; a player who cannot is reported once (cannot_prompt) and sees no bell.
local function bellSlot(): string?
	-- (buildInstant, issue 4734) builds take no time: nothing to ring for, and Roblox is not asked
	if not BellPillRules.active(LiveFlags.isOn) or BuildRules.allNow(LiveFlags.isOn) then
		return nil
	end
	-- (bellReal, issue 3052) no bell where the server cannot send the message it promises; Roblox is not asked either
	if
		not NotifyRules.bellOffered(
			LiveFlags.isOn(NotifyRules.READY_FLAG),
			ReplicatedStorage:GetAttribute(NotifyRules.READY_ATTRIBUTE)
		)
	then
		return nil
	end
	local now = os.time() + clockOffset
	if BellPillRules.pick(builds, now) == nil then
		return nil
	end
	if bell.canAsk == nil then
		if not bell.checking then
			bell.checking = true
			task.spawn(function()
				local ok, result = pcall(function()
					return ExperienceNotificationService:CanPromptOptInAsync()
				end)
				bell.canAsk = ok and result == true
				UI.refreshBuildFinish()
			end)
		end
		return nil
	end
	if bell.canAsk == false and not bell.toldCannot then
		bell.toldCannot = true
		Remotes.event("ReportOptIn"):FireServer("cannot_prompt")
	end
	return BellPillRules.slot(builds, now, bell.canAsk, bell.asked, LiveFlags.isOn)
end

-- (pillBell) The bell pressed: only this opens Roblox's prompt, once for that build.
local function onBell(slot: string)
	local build = builds[slot]
	if build == nil or bellSlot() ~= slot then
		return
	end
	bell.asked[BellPillRules.key(slot, build)] = true
	UI.refreshBuildFinish()
	if pcall(function()
		ExperienceNotificationService:PromptOptIn()
	end) then
		Remotes.event("ReportOptIn"):FireServer("shown")
	end
end

local function anyRunning(): boolean
	-- (buildInstant, issue 4734) no countdown to redraw for
	return next(builds) ~= nil and not BuildRules.allNow(LiveFlags.isOn)
end

-- While the window shows and a build runs, redraw each second for its countdown.
local function tick()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while
			(UI.isOpen(BuildViewRules.WINDOW) or UI.isOpen(HelperViewRules.WINDOW)) and anyRunning()
		do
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
	rawCredits: unknown,
	rawReady: unknown
)
	builds = BuildRules.cleanBuilds(rawBuilds)
	haveState = true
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
	-- the tracker pills (switch buildTrack, issue 1511): the item ids waiting for a tap come fifth. Read before the
	-- draw, because the rows show a waiting build as "Tap to finish" and not as one still to buy (issue 1957).
	local ready: { string } = {}
	table.clear(readyNow)
	if type(rawReady) == "table" then
		for _, id in rawReady :: { unknown } do
			if type(id) == "string" and BuildRules.ITEMS[id] and #ready < 8 then
				table.insert(ready, id)
				readyNow[id] = true
			end
		end
	end
	draw()
	tick()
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
	-- (finishPill, issue 1755) Finish now on a running build's pill; the server checks the switches, the build, the
	-- time left and the saved finishes again, and Roblox's own prompt confirms a purchase
	UI.useBuildFinish(finishOffer, function(slot: string)
		if FinishPillRules.active(LiveFlags.isOn) then
			Remotes.event("RequestFinish"):FireServer(slot)
		end
	end)
	for _, tier in FinishRules.TIERS do
		ReplicatedStorage:GetAttributeChangedSignal(Products.PRICE_PREFIX .. tier.key)
			:Connect(UI.refreshBuildFinish)
	end
	-- (pillBell, issue 1837) the long build bell on a pill. The Builds board reports the prompt closing while its own
	-- bell is the one in use, so only one of the two ever reports
	UI.useBuildBell(bellSlot, onBell)
	-- (bellReal) the server's word or the switch arriving redraws the pill
	ReplicatedStorage:GetAttributeChangedSignal(NotifyRules.READY_ATTRIBUTE)
		:Connect(UI.refreshBuildFinish)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. NotifyRules.READY_FLAG)
		:Connect(UI.refreshBuildFinish)
	ExperienceNotificationService.OptInPromptClosed:Connect(function()
		if BellPillRules.active(LiveFlags.isOn) then
			Remotes.event("ReportOptIn"):FireServer("closed")
		end
	end)
	local function press(kind: string, id: string)
		if not LiveFlags.isOn(BuildViewRules.FLAG) then
			return
		end
		if kind == "build" and busyIds[id] and LiveFlags.isOn(BuildViewRules.BUSY_ROWS_FLAG) then
			offerBuilder() -- (busyRows, issue 1934) the one builder is busy: the tap offers the second builder
			return
		end
		if kind == "build" then
			Remotes.event("RequestBuild"):FireServer(id)
		elseif kind == "tool" then
			Remotes.event("RequestBuyTool"):FireServer(id)
		elseif kind == "bow" then
			Remotes.event("RequestBuyBow"):FireServer(id)
		end
	end
	UI.onBuildPress(press)
	-- (helperTabs) the Your tub tab's button: a Tub look step, the same path as its Build press
	UI.onHelperTubPress(function(id: string)
		if LiveFlags.isOn(HelperTabRules.FLAG) and table.find(HelperTabRules.IDS, id) then
			press("build", id)
		end
	end)
	-- (busyOffer, issue 1741) See opens the Shop at the Second Builder pass; the Shop sells it, nothing is bought here
	UI.onBuildOffer(function()
		if not LiveFlags.isOn(BuildViewRules.BUSY_FLAG) then
			return
		end
		-- (busyBuy, issue 1863, Derek 2026-12-06: "if someone clicks the 2 builders prompt them to buy it no need for
		-- this little explanation pop up window") the tap asks the server for the pass's own purchase prompt, as the
		-- coin offer does; Roblox's prompt shows the price and is the only confirm
		offerBuilder()
	end)
	UI.onOpened(function(name: string)
		if name == HelperViewRules.WINDOW and LiveFlags.isOn(HelperTabRules.FLAG) then
			draw()
			tick()
		end
		if name == BuildViewRules.WINDOW then
			order = nil -- (buildOrder) sorted again on each open
			upgradeOrder = nil
			draw()
			tick()
			UI.refreshBuildFinish() -- (finishPill) an offer first seen now is reported now
		end
	end)
	-- coins too, so a row turns green the moment the player can afford it (#825)
	local names =
		{ BowRules.ATTRIBUTE, Passes.ATTRIBUTE_PREFIX .. "SecondBuilder", Wallet.ATTRIBUTE }
	table.insert(names, CatRules.TIER_ATTRIBUTE) -- (spaRarer) the chances on the Spa Level bar
	table.insert(names, CatRules.RARER_ATTRIBUTE)
	for _, id in ToolRules.IDS do
		table.insert(names, ToolRules.ATTRIBUTE_PREFIX .. id)
	end
	for _, name in names do
		player:GetAttributeChangedSignal(name):Connect(draw)
	end
	local flags = {
		BuildViewRules.FLAG,
		BuildViewRules.BUSY_FLAG,
		BowRules.FLAG,
		"toolsBoard",
		"dryerLevels", -- ToolRules.DRYER_FLAG: the Blow Dryer's row comes and goes with its switch (issue 4729)
		"builds",
		"buildPark", -- BuildLineRules.PARK_FLAG: the parked builds leave the menu, and their one line shows
		HelperTabRules.FLAG, -- (helperTabs) the Your tub tab comes and goes with its switch
		"hotelEarly", -- BuildLineRules.EARLY_FLAG: the Cat Hotel's row opens with Spa Level 2 (issue 4000)
		"hotelQuick", -- BuildRules.HOTEL_QUICK_FLAG: the Cat Hotel's row says 10 seconds (issue 4188)
		"spaQuick", -- BuildRules.SPA_QUICK_FLAG: Spa Level 2's row says 30 seconds (issue 4289)
		"spaEarly", -- SpaTierRules.EARLY_FLAG: Spa Level 2's and the Cat Hotel's price and needs (issue 4765)
		SpaRarerRules.FLAG, -- (spaRarer) the Spa Level bar shows the rarer cats it brings
		BuildRules.ALL_NOW_FLAG, -- (buildInstant, issue 4733) no row shows a time or waits for the builder
	}
	for _, flag in BuildRules.itemFlags() do
		table.insert(flags, flag)
	end
	DeviceWords.onChanged(draw) -- (deviceWords) the ready rows name the device in use
	for _, flag in flags do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(draw)
	end
	draw()
end

return BuildWindowController
