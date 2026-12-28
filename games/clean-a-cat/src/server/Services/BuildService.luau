--!strict
-- BuildService: stations and rooms that take time (BuildRules). A player at the builder board starts a build;
-- the server checks the switch, the distance, the slot, the order and the price, takes the coins and saves the
-- end time (os.time()). Every second it finishes builds whose time has passed, and on join it finishes those
-- that passed while the player was away, with a BuildFinished moment for the celebration.
-- Behind the LiveFlags switch `builds`.
--
-- Finish now (FinishRules, issue 515, with the switch finishNow on as well): a running build's board prompt offers
-- to finish it for Robux, priced by the time left, never under 15 s left. A tap (RequestFinish) is checked like a
-- build; when one of the player's saved credits covers the tier it is spent and the build finishes at once, with no
-- purchase. Otherwise Roblox's purchase prompt opens for that tier's developer product, and the build finishes when
-- PurchaseService grants the receipt. A receipt for a build that already ended becomes a credit for the next one.
-- Waiting is always free.
-- (switch noSkipRewards, issue 4736) No reward gives a saved credit any more, and the ones a save holds are paid out in
-- coins (FinishRules.cashOut), once: at the join, when the switch goes on, or when a late receipt would have kept one.
--
-- Tap to finish (BuildReadyRules, issue 1511, with the switch buildTrack on as well): a build whose time is up no
-- longer finishes by itself. It leaves its slot, so the builder is free, and waits in save.readyBuilds until the
-- player taps its pill on the left (RequestCollectBuild); then it is built with the same moment and notice. With the
-- switch off, waiting builds are built by themselves on the next tick.
--
-- Built at once (switch buildInstant, issue 4733; Derek, 2026-12-27: "make everything purchased instant"): a build is
-- finished the moment it is paid for (BuildRules.instant), with its finish scene: no slot, no timer, no tap, no builder.
-- A build a save still has running or waiting is finished on the next tick or at the join, with one line and no scenes.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildReadyRules = require(Shared:WaitForChild("BuildReadyRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelSkipRules = require(Shared:WaitForChild("HotelSkipRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TrueWordsRules = require(Shared:WaitForChild("TrueWordsRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local DayService = require(script.Parent:WaitForChild("DayService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local OwnerModeService = require(script.Parent:WaitForChild("OwnerModeService"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local FLAG = "builds"
local SCENE_FLAG = "buildScene" -- (issue 3329) the client's ghost and finish scene (Effects/BuildScene)
local CRATE_WALLS_FLAG = "crateWalls" -- (issue 4442) a wallpaper from a Decor Crate goes on the walls too

local BuildService = {}

local pending: { [Player]: string } = {} -- the slot the player asked to finish while Roblox's prompt is open
local offerSeen: { [Player]: { [string]: boolean } } = {} -- builds ("item:endsAt") whose Finish now was logged

local function nearBoard(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	return ((root :: BasePart).Position - SpaLayout.spot("SpotBuilder", player).Position).Magnitude
		<= BuildRules.SERVER_REACH
end

-- (catHotel) Within reach of the hotel behind the back door, where its own builds start and finish too.
local function nearHotel(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") or SpaLayout.slotOf(player) == nil then
		return false
	end
	return ((root :: BasePart).Position - SpaLayout.spot(ExpansionRules.SPOT, player).Position).Magnitude
		<= HotelRules.SERVER_REACH
end

-- The save's builds as BuildRules works on them, with the running builds read through a check.
-- (saveKeep) One slot's build as this server reads it, or nil for one it does not know.
local function checkedBuild(slot: string, raw: unknown): BuildRules.Build?
	return BuildRules.cleanBuilds({ [slot] = raw })[slot]
end

local function stateOf(save: any): BuildRules.State
	local builds = BuildRules.cleanBuilds(save.builds)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		-- A running build of an item this server does not know (a newer server started it) is parked in
		-- save.keptBuilds, untouched, and its slot is free here. A server that knows it puts it back when the slot
		-- is free, with its end time as it was.
		local kept = SaveKeep.park(save.builds, save.keptBuilds, BuildRules.isStranger)
		save.keptBuilds = SaveKeep.restore(kept, builds, checkedBuild)
	end
	save.builds = builds
	return save :: BuildRules.State
end

local function creditsOf(save: any): { [string]: number }
	local credits = FinishRules.cleanCredits(save.finishCredits)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		-- A credit of a tier this server does not have stays in the save. creditFor and the client read credits by
		-- the tiers they know, so it is never spent or shown here.
		SaveKeep.putBack(credits, save.finishCredits, FinishRules.isStranger)
	end
	save.finishCredits = credits
	return credits
end

local function finishOn(): boolean
	return LiveFlags.isOn(FLAG) and LiveFlags.isOn(FinishRules.FLAG)
end

local function trackOn(): boolean
	return LiveFlags.isOn(FLAG) and LiveFlags.isOn(BuildReadyRules.FLAG)
end

-- (buildTrack) The save's builds that wait for the player's tap, read through a check. A copy: keepReady writes it
-- back. (saveKeep) A waiting build of an item this server does not know rides along untouched; nothing here reads,
-- lists or builds it.
local function readyOf(save: any): BuildReadyRules.Ready
	local ready = BuildReadyRules.clean(save.readyBuilds)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		SaveKeep.putBack(ready, save.readyBuilds, BuildReadyRules.isStranger)
	end
	return ready
end

-- Writes the waiting builds back. An empty list leaves the save without the field, as a save that never had the
-- switch on is.
local function keepReady(save: any, ready: BuildReadyRules.Ready)
	save.readyBuilds = if next(ready) ~= nil then ready else nil
end

-- (buildScene) Brings catalogue build `id`'s pieces (the walk-in room's own too) back into Assets.
local function needPiece(id: string)
	for _, places in { CatalogueRules.PLACES, CatalogueRules.WALL_PLACES } do
		local place = places[id]
		if place then
			AssetStashService.need(place.model)
			AssetStashService.need(CatalogueRules.modelFor(place.model, true))
		end
	end
end

-- Tells the client the running builds, the finished stations and the server's clock for the countdowns.
local function send(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local state = stateOf(save)
	local built = {}
	for _, id in BuildRules.IDS do
		if state.stations[id] then
			table.insert(built, id)
		end
	end
	local credits = if finishOn() then creditsOf(save) else {}
	local ready = if trackOn() then BuildReadyRules.list(readyOf(save)) else {}
	-- (switch buildScene, issue 3329) a running or ready catalogue build's piece leaves the asset stash, so the client
	-- can draw its ghost and its finish scene before the server places it; nothing else changes
	if LiveFlags.isOn(SCENE_FLAG) then
		for _, build in state.builds do
			needPiece(build.item)
		end
		local readyIds: { string } = ready
		for _, id in readyIds do
			needPiece(id)
		end
	end
	NetService.fire(player, "Builds", state.builds, built, os.time(), credits, ready)
end

-- (wallpaperOn, issue 3994) A built wall look (the Bubble Wallpaper) whose build just finished goes on the walls by
-- itself while no wallpaper is on: the save already has the build, and PassWearService checks that it is owned.
local function wearBuilt(player: Player, id: string)
	if
		LiveFlags.isOn(PassWearRules.BUILT_ON_FLAG)
		and LiveFlags.isOn(PassWearRules.BUILT_FLAG)
		and PassWearRules.isBuilt(PassWearRules.THEME, id)
	then
		PassWearService.gotten(player, PassWearRules.THEME, id, "build")
	end
end

-- After a build finished early (paid or with a credit) or on the player's tap (buildTrack): the same moment and
-- notice as one that ran its time.
local function finishedEarly(player: Player, id: string)
	wearBuilt(player, id)
	NetService.fire(player, "BuildFinished", id)
	-- (quietNotices) the player just tapped or paid for it and the build appears in front of them
	NetService.done(player, TrueWordsRules.notice(`{BuildRules.ITEMS[id].name} is ready!`))
	StationService.refresh(player)
	send(player)
end

-- True when no long build (LONG_SECONDS or more) is built yet: a finish now is on the first long build.
local function noLongBuilt(state: BuildRules.State): boolean
	for id in state.stations do
		local item = BuildRules.item(id, LiveFlags.isOn)
		if item and item.seconds >= BuildRules.LONG_SECONDS then
			return false
		end
	end
	return true
end

-- skip_offer_seen, once per build, the first second a priced Finish now stands on the board within reach.
local function logOffer(player: Player, build: BuildRules.Build, now: number)
	local tier = FinishRules.tier(build.endsAt - now, LiveFlags.isOn)
	local seen = offerSeen[player] or {}
	offerSeen[player] = seen
	local key = `{build.item}:{build.endsAt}`
	if tier and not seen[key] and PurchaseService.priced(FinishRules.TIERS[tier].key) then
		seen[key] = true
		Telemetry.event(player, "skip_offer_seen", 1, { tostring(tier) })
	end
end

local function logOffers(player: Player, state: BuildRules.State, now: number)
	-- (finishPill) the board carries no offer then; the pill's is reported as the player sees it (onFinishSeen)
	if not finishOn() or FinishPillRules.active(LiveFlags.isOn) or not nearBoard(player) then
		return
	end
	for _, build in state.builds do
		logOffer(player, build, now)
	end
end

-- (finishPill, issue 1755) The client says the Build window showed a priced Finish now on the pill of the build in
-- `rawSlot`. Only logged, once a build, and only for a build that runs with a price on the server's own clock.
local function onFinishSeen(player: Player, rawSlot: unknown)
	if not finishOn() or not FinishPillRules.active(LiveFlags.isOn) then
		return
	end
	local slot = Guard.oneOf(rawSlot, BuildRules.SLOTS)
	local save = DataService.get(player)
	if slot == nil or save == nil then
		return
	end
	local build = stateOf(save).builds[slot]
	if build then
		logOffer(player, build, os.time())
	end
end

-- (tubBuilds with dirtLevels) coins back, once, for the old stations this save built (BuildRules.oldRefund).
local function refundOld(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	-- a VIP Room still building under noVipRoom ends now, so its coins come back and the builder is free
	local ended = BuildRules.endTakenOut(stateOf(save), LiveFlags.isOn)
	if #ended > 0 then
		StationService.refresh(player)
		send(player)
	end
	local coins, ids = BuildRules.oldRefund(save.stations, save.oldRefunds, LiveFlags.isOn)
	if #ids == 0 then
		return
	end
	for _, id in ids do
		save.oldRefunds[id] = true
	end
	save.coins += coins
	WalletService.show(player)
	-- (roomsGone, issue 4441) the hotel's rooms say so in their own line, also beside an old station's
	local rooms = 0
	for _, id in ids do
		if HotelRules.isBuild(id) then
			rooms += (BuildRules.item(id, LiveFlags.isOn) :: BuildRules.Item).price
		end
	end
	if rooms > 0 then
		NetService.notice(player, `Your extra hotel rooms closed: {rooms} coins back`)
	end
	if coins > rooms then
		local text = if table.find(ids, "VipRoom")
			then `The VIP Room has closed: {coins - rooms} coins back`
			else `Your old stations made room for tubs: {coins - rooms} coins back`
		NetService.notice(player, text)
	end
	Telemetry.economy(
		player,
		"coins",
		"source",
		coins,
		save.coins,
		"Gameplay",
		"old_station_refund"
	)
end

local function finishFor(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local state = stateOf(save)
	local now = os.time()
	local done: { string }
	local held = 0
	-- (tubNow, issue 3729) a tub look that was building when the switch went on is built now
	-- (buildInstant, issue 4733) and so is every build
	local instant = BuildRules.endInstant(state, LiveFlags.isOn)
	local allNow = BuildRules.allNow(LiveFlags.isOn)
	-- (hotelQuick, issue 4188; spaQuick, issue 4289) a Cat Hotel or Spa Level 2 build that was running with the old time
	-- ends in its quick time
	local sooner = BuildRules.shortenQuick(state, now, LiveFlags.isOn)
	if trackOn() then
		-- time up: the build leaves its slot and waits for the player's tap. One whose item has left the game while
		-- it waited (a switch) is built by itself, so nothing waits that the player cannot see.
		local ready = readyOf(save)
		held = #BuildReadyRules.hold(state, ready, now)
		done = BuildReadyRules.drain(state, ready, function(id: string): boolean
			-- (tubNow) a tub look waiting for its tap is built too
			return BuildRules.shown(id, LiveFlags.isOn)
				and not BuildRules.instant(id, LiveFlags.isOn)
		end)
		keepReady(save, ready)
	else
		done = BuildRules.finish(state, now)
		if save.readyBuilds ~= nil then
			-- the switch went off with builds waiting: they are built now, so turning it off strands nothing
			local ready = readyOf(save)
			for _, id in BuildReadyRules.drain(state, ready) do
				table.insert(done, id)
			end
			keepReady(save, ready)
		end
	end
	for _, id in instant do
		table.insert(done, id)
	end
	logOffers(player, state, now)
	if #done == 0 then
		if held > 0 then
			StationService.refresh(player) -- the builder puts the hammer down
			send(player)
		elseif sooner then
			send(player) -- the new end time, so the bar and the time left follow
		end
		return
	end
	if allNow then
		-- (buildInstant) builds from before the switch, paid for then: they just stand, with one line and no scene each
		local names: { string } = {}
		for _, id in done do
			if BuildRules.shown(id, LiveFlags.isOn) then
				wearBuilt(player, id)
				table.insert(names, BuildRules.ITEMS[id].name)
			end
		end
		if #names > 0 then
			NetService.notice(
				player,
				TrueWordsRules.notice(
					if #names == 1 then `{names[1]} is ready!` else "Your builds are ready!"
				)
			)
		end
		table.clear(done)
	end
	for _, id in done do
		-- (roomsGone, issue 4441) a build that left the game while it ran or waited has no scene: refundOld says it
		if BuildRules.shown(id, LiveFlags.isOn) then
			wearBuilt(player, id)
			NetService.fire(player, "BuildFinished", id)
			NetService.notice(
				player,
				TrueWordsRules.notice(`{BuildRules.ITEMS[id].name} is ready!`)
			)
		end
	end
	refundOld(player) -- an old station whose build was running when the switches went on
	StationService.refresh(player)
	send(player)
end

-- (noSkipRewards, issue 4736) The saved Finish nows this save holds become coins. The credits leave the save in the same
-- step as the coins go in, so they are paid once, and one an older server gives later is paid at the next join.
local function cashSkips(player: Player)
	local save: any = DataService.get(player)
	if
		save == nil
		or not LiveFlags.isOn(FinishRules.NO_REWARD_FLAG)
		or type(save.finishCredits) ~= "table"
		or next(save.finishCredits) == nil
	then
		return
	end
	local coins, count = FinishRules.cashOut(creditsOf(save))
	if count == 0 then
		return
	end
	save.coins += coins
	WalletService.show(player)
	if LiveFlags.isOn(FLAG) then
		send(player)
	end
	NetService.notice(
		player,
		if count == 1
			then `Your saved Finish now became {coins} coins!`
			else `Your {count} saved Finish nows became {coins} coins!`,
		"info",
		"Coins"
	)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "skip_cash")
end

local function onBuild(player: Player, rawId: unknown)
	if not LiveFlags.isOn(FLAG) then
		return
	end
	local id = Guard.oneOf(rawId, BuildRules.offered(LiveFlags.isOn)) -- an item whose switch is off is refused
	local save = DataService.get(player)
	-- the Build window (switch buildWindow, issue 751) starts a build from anywhere; every other check stays
	-- the hotel's builds start at the back door or in the hotel too (HotelRules.isBuild)
	local reach = LiveFlags.isOn(BuildRules.WINDOW_FLAG)
		or nearBoard(player)
		or (id ~= nil and HotelRules.isBuild(id) and nearHotel(player))
	if id == nil or save == nil or not reach then
		return
	end
	-- (buildInstant, issue 4733) what still runs or waits from before the switch is built first: it is never sold again,
	-- and a build that needs it is not refused
	if BuildRules.allNow(LiveFlags.isOn) then
		finishFor(player)
	end
	local state = stateOf(save)
	local track = trackOn()
	-- (buildTrack) a build that waits for its tap is not built yet: say so instead of "Build the Second Tub first"
	local waits = if track then BuildReadyRules.blocks(readyOf(save), id) else nil
	if waits then
		NetService.notice(player, waits, "warning")
		return
	end
	local builders = if PassService.owns(player, "SecondBuilder") then 2 else 1
	local ok, reason = BuildRules.canStart(state, id, LiveFlags.isOn, builders)
	if not ok then
		NetService.notice(
			player,
			TrueWordsRules.notice(reason or "Can't build that yet"),
			"warning"
		)
		return
	end
	local now = os.time()
	local spent = BuildRules.start(state, id, now, LiveFlags.isOn, builders)
	-- (tubNow, issue 3729) a tub look is built on purchase: no slot, no timer, no tap to collect
	if BuildRules.instant(id, LiveFlags.isOn) then
		if state.stations[id] ~= true then
			return
		end
		WalletService.show(player)
		-- (buildInstant) its pieces leave the asset stash now, for the client's finish scene
		if BuildRules.allNow(LiveFlags.isOn) and LiveFlags.isOn(SCENE_FLAG) then
			needPiece(id)
		end
		finishedEarly(player, id)
		if spent > 0 then
			Telemetry.economy(player, "coins", "sink", spent, state.coins, "Shop", id)
		end
		Telemetry.onboarding(player, "first_upgrade")
		if BuildRules.allNow(LiveFlags.isOn) then
			-- the funnels keep their steps: the build started and was finished with this one tap
			Telemetry.onboarding(player, "first_build_started")
			Telemetry.hook(player, "build_collected")
		end
		return
	end
	-- (spaTiersFree) a free tier up spends 0, so a start shows in the slot and not in the coins
	local running = BuildRules.buildOf(state.builds, id)
	if running == nil then
		return
	end
	WalletService.show(player)
	local item = BuildRules.item(id, LiveFlags.isOn) :: BuildRules.Item
	-- (buildDay, issue 1994) the part of the build inside Speedy Build Day windows ahead goes 5 times as fast
	running.endsAt = DayService.buildEnds(now, running.endsAt - now)
	StationService.refresh(player)
	send(player)
	-- (quietNotices) the tracker pill shows the build
	NetService.done(
		player,
		if track then BuildReadyRules.startText(item.name) else `Building the {item.name}`
	)
	if spent > 0 then
		Telemetry.economy(player, "coins", "sink", spent, state.coins, "Shop", id)
	end
	-- a station build is an upgrade too: a player who builds before buying a tool reaches first_upgrade here
	Telemetry.onboarding(player, "first_upgrade")
	Telemetry.onboarding(player, "first_build_started")
	if item.seconds >= BuildRules.LONG_SECONDS then
		Telemetry.onboarding(player, "first_long_build_started")
		Telemetry.event(player, "long_build_started", item.seconds / 3600, { id })
	end
end

local function onFinish(player: Player, rawSlot: unknown)
	if not finishOn() then
		return
	end
	local slot = Guard.oneOf(rawSlot, BuildRules.SLOTS)
	local save = DataService.get(player)
	if slot == nil or save == nil then
		return
	end
	local state = stateOf(save)
	local build = state.builds[slot]
	-- at the board, or for one of the hotel's builds at the hotel (its door's prompt); (finishPill, issue 1755) from
	-- anywhere once the button is on the Build window's pill, as a build is started from there
	if
		not (
			FinishPillRules.active(LiveFlags.isOn)
			or nearBoard(player)
			or (build and HotelRules.isBuild(build.item) and nearHotel(player))
		)
	then
		return
	end
	-- (ownerMode, issue 3385) the owner with owner mode on finishes any running build free, as often as he likes
	if build and OwnerModeService.freeSkips(player) then
		local id = FinishRules.finish(state, slot)
		if id then
			finishedEarly(player, id)
		end
		return
	end
	local tier = if build then FinishRules.tier(build.endsAt - os.time(), LiveFlags.isOn) else nil
	if tier == nil then
		return -- nothing running there, or under 15 s left: no price
	end
	local credits = creditsOf(save)
	local credit = FinishRules.creditFor(credits, tier)
	if credit and FinishRules.spendCredit(credits, credit) then
		local id = FinishRules.finish(state, slot)
		if id then
			NetService.done(player, "Used your saved Finish now")
			finishedEarly(player, id)
			Telemetry.event(player, "skip_credit_used", 1, { tostring(credit) })
		end
		return
	end
	if PurchaseService.prompt(player, FinishRules.TIERS[tier].key) then
		pending[player] = slot
	end
end

-- (hotelGroupSkip, issue 3371) Whether Roblox says the player is in the group: the quick answer, then, when that is no,
-- the group list read afresh (a join made moments ago in the prompt may not be in the first answer yet). Yields.
local function inGroup(player: Player): boolean
	local ok, result = pcall(function()
		return player:IsInGroupAsync(GiftRules.GROUP_ID)
	end)
	if ok and result == true then
		return true
	end
	local listed, groups = pcall(function()
		return GroupService:GetGroupsAsync(player.UserId)
	end)
	if not listed or type(groups) ~= "table" then
		return false
	end
	for _, group in groups do
		if type(group) == "table" and group.Id == GiftRules.GROUP_ID then
			return true
		end
	end
	return false
end

local skipping: { [Player]: boolean } = {}

-- (hotelGroupSkip) The Join button on the Cat Hotel skip card: a member of the group finishes the running Cat Hotel
-- build for free, once; anyone else is told to join. Only the hotel's own build can be skipped this way.
local function onHotelSkip(player: Player)
	if not LiveFlags.isOn(HotelSkipRules.FLAG) or skipping[player] then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	if BuildRules.buildOf(stateOf(save).builds, HotelRules.ID) == nil then
		return -- nothing to skip: the hotel's build is not running
	end
	skipping[player] = true
	local member = inGroup(player)
	skipping[player] = nil
	if not member then
		NetService.notice(player, HotelSkipRules.NOT_YET)
		return
	end
	-- the save may have moved on while Roblox answered: read the build again before it is finished
	local state = stateOf(save)
	local now, slot = BuildRules.buildOf(state.builds, HotelRules.ID)
	if player.Parent ~= Players or now == nil or slot == nil then
		return
	end
	local id = FinishRules.finish(state, slot)
	if id then
		finishedEarly(player, id)
		NetService.done(player, HotelSkipRules.DONE)
	end
end

-- (buildTrack) The player's tap on a build that waits: `rawWhat` is its item id, or a slot name for the one of that
-- slot that was ready first. Only a build the server itself put in the waiting list can be named, and it leaves the
-- list as it is built, so a second tap or a made up name does nothing. No distance check: the pill is on the HUD.
local function onCollect(player: Player, rawWhat: unknown)
	if not trackOn() then
		return
	end
	local save = DataService.get(player)
	if save == nil or type(rawWhat) ~= "string" or #rawWhat > 40 then
		return
	end
	local state = stateOf(save)
	local ready = readyOf(save)
	local id = BuildReadyRules.collect(state, ready, rawWhat)
	if id == nil then
		return
	end
	keepReady(save, ready)
	finishedEarly(player, id)
	Telemetry.hook(player, "build_collected") -- (returnFunnelV2, issue 2155)
end

-- The grant for a Finish now of tier `paid`: the build asked for, or any build it covers; nothing to finish keeps
-- it as a credit. Changes only the save, then tells the player once the receipt is handled.
local function grantFinish(paid: number): PurchaseService.Grant
	return function(player: Player, save, _receipt): boolean
		local state = stateOf(save)
		local slot = FinishRules.target(state, os.time(), paid, pending[player])
		pending[player] = nil
		if slot == nil then
			FinishRules.addCredit(creditsOf(save), paid)
			task.defer(function()
				if LiveFlags.isOn(FinishRules.NO_REWARD_FLAG) then
					cashSkips(player) -- (issue 4736) its worth in coins now: nothing is kept for a later build
					return
				end
				NetService.notice(player, "Your Finish now is saved for a later build")
				send(player)
			end)
			return true
		end
		local firstLong = noLongBuilt(state)
		local id = FinishRules.finish(state, slot) :: string
		task.defer(finishedEarly, player, id)
		Telemetry.event(player, "skip_bought", 1, {
			tostring(paid),
			if firstLong and BuildRules.ITEMS[id].seconds >= BuildRules.LONG_SECONDS
				then "true"
				else "false",
		})
		return true
	end
end

-- (switch checkinBest, issue 1937) A free saved Finish now of tier `tier`, from the check in card. False with Finish
-- now off, noSkipRewards on, no save or a tier that is not one: then nothing was given and the caller pays its worth
-- another way.
function BuildService.giveCredit(player: Player, tier: number): boolean
	local save = DataService.get(player)
	if
		save == nil
		or not finishOn()
		or LiveFlags.isOn(FinishRules.NO_REWARD_FLAG)
		or FinishRules.TIERS[tier] == nil
	then
		return false
	end
	FinishRules.addCredit(creditsOf(save), tier)
	send(player)
	return true
end

-- (townStall, issue 2050) Whether the Travelling Stall may build `id` for the player at once: builds on, the item
-- offered now, not built, not running and not waiting for its tap, and everything canStart asks before it (the build
-- before it, a tier's list, the spa's tier) in place. The slot's running build and the coins are not asked: the
-- stall takes its own price and uses no build slot. (decorAny, issue 4522) `anyOrder` true, a Decor Crate's piece: the
-- build before it and the spa's tier are not asked either, so the crate gives any piece not built yet.
function BuildService.canGiveBuilt(player: Player, id: string, anyOrder: boolean?): boolean
	if not LiveFlags.isOn(FLAG) or Guard.oneOf(id, BuildRules.offered(LiveFlags.isOn)) == nil then
		return false
	end
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	local state = stateOf(save)
	for _, build in state.builds do
		if build.item == id then
			return false
		end
	end
	if save.readyBuilds ~= nil and readyOf(save)[id] ~= nil then
		return false
	end
	return BuildRules.canGive(state.stations, id, LiveFlags.isOn, anyOrder)
end

-- (townStall) Builds `id` at once for the stall, when canGiveBuilt allows it; the caller has taken the coins.
function BuildService.giveBuilt(player: Player, id: string, anyOrder: boolean?): boolean
	if not BuildService.canGiveBuilt(player, id, anyOrder) then
		return false
	end
	local save = DataService.get(player) :: any
	save.stations[id] = true
	if LiveFlags.isOn(CRATE_WALLS_FLAG) then
		wearBuilt(player, id) -- (crateWalls, issue 4442) the Bubble Wallpaper goes on the walls, as when it is built
	end
	StationService.refresh(player)
	send(player)
	return true
end

function BuildService.Init(_services: { [string]: any })
	-- in Init, so every grant is in before PurchaseService.Start takes receipts
	for index, tier in FinishRules.TIERS do
		PurchaseService.register(tier.key, grantFinish(index))
	end
end

function BuildService.Start()
	-- (buildInstant, issue 4733) several builds can be bought in a row, so quick taps are not dropped
	NetService.on("RequestBuild", { perSecond = 2, burst = 4 }, onBuild)
	NetService.on("RequestFinish", { perSecond = 1, burst = 2 }, onFinish)
	NetService.on(HotelSkipRules.REMOTE, { perSecond = 0.5, burst = 2 }, onHotelSkip)
	NetService.on(FinishPillRules.SEEN_REMOTE, { perSecond = 1, burst = 2 }, onFinishSeen)
	NetService.on(BuildReadyRules.REMOTE, { perSecond = 2, burst = 3 }, onCollect)
	PurchaseService.closed:Connect(function(player: Player, _key: string, bought: boolean)
		if not bought then
			pending[player] = nil
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		pending[player] = nil
		offerSeen[player] = nil
	end)
	DataService.onLoaded:Connect(function(player: Player, save)
		-- Read before anything finishes: was a long build running when the player left?
		Telemetry.returnedDay2(
			player,
			BuildRules.longRunningAt(
				stateOf(save),
				DataService.lastSeenAtLoad(player) or save.lastSeen,
				LiveFlags.isOn
			)
		)
		if LiveFlags.isOn(FLAG) then
			send(player)
			finishFor(player) -- builds that finished while the player was away wait for them here
		end
		refundOld(player)
		cashSkips(player)
	end)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FinishRules.NO_REWARD_FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				cashSkips(player)
			end
		end)
	for _, flag in
		{
			BuildRules.TUBS_FLAG,
			DirtRules.FLAG,
			"noVipRoom",
			BuildRules.ROOMS_GONE_FLAG,
			"hotelExpeditions",
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					if LiveFlags.isOn(FLAG) then
						finishFor(player) -- (roomsGone) one waiting for its tap is built first, so all is paid at once
					end
					refundOld(player)
				end
			end)
	end
	for _, flag in { FLAG, FinishRules.FLAG, BuildReadyRules.FLAG, BuildRules.ALL_NOW_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if LiveFlags.isOn(FLAG) then
					for _, player in Players:GetPlayers() do
						send(player)
					end
				end
			end)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			if LiveFlags.isOn(FLAG) then
				for _, player in Players:GetPlayers() do
					finishFor(player)
				end
			end
		end
	end)
end

return BuildService
