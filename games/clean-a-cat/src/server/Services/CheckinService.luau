--!strict
-- CheckinService: the seven day check in card (CheckinRules, issue 517). It keeps the Player attributes CheckinReady
-- (the card's day waiting, 1 to 7, or nil) and CheckinDays (days taken on this card) up to date, so Design's card
-- can show itself between washes; a tap on its button asks RequestCheckin, and the server gives that day's reward
-- once. A day is the player's own calendar day (SaveSchema.day) on the server's clock.
--
-- It also keeps the player's time zone, once (ReportTimeZone, whole hours from -12 to +14): the quest book (issue 516)
-- and this card count days from it, and it is never taken again, so changing a clock cannot bring a day early.
-- Behind the LiveFlags switch checkinCard.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local CheckinRules = require(Shared:WaitForChild("CheckinRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local QUESTS_FLAG = "quests" -- QuestRules.FLAG: the quest book counts days from the same time zone
local CHECK_SECONDS = 5 -- how often the waiting day is looked at again (the first card's 3:45, midnight)

local CheckinService = {}

local function plusOn(): boolean
	return LiveFlags.isOn(CheckinRules.FLAG) and CheckinRules.plusOn(LiveFlags.isOn)
end

-- (switch checkinBest, issue 1937) the newest list: supplies and saved Finish nows, no bow
local function bestOn(): boolean
	return LiveFlags.isOn(CheckinRules.FLAG) and LiveFlags.isOn(CheckinRules.BEST_FLAG)
end

-- (checkinPlus) Is Lucky Hour running for `player`: their wash pay doubles (SpaService)?
function CheckinService.lucky(player: Player): boolean
	local save = DataService.get(player)
	return plusOn() and save ~= nil and (save.checkin.lucky or 0) > 0
end

-- (switch dayTwoSure, issue 5297) the day of the save's first join, on its own calendar as today's is; nil with the
-- switch off or no first join known (createdStamp off), where nothing changes.
local function joinedDay(save: SaveSchema.Save): number?
	if save.createdAt <= 0 or not LiveFlags.isOn(CheckinRules.SURE_FLAG) then
		return nil
	end
	return SaveSchema.day(save, save.createdAt)
end

local function show(player: Player)
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CheckinRules.FLAG) then
		player:SetAttribute(CheckinRules.READY_ATTRIBUTE, nil)
		player:SetAttribute(CheckinRules.DAYS_ATTRIBUTE, nil)
		player:SetAttribute(CheckinRules.NEXT_ATTRIBUTE, nil)
		return
	end
	local ready = CheckinRules.ready(
		save.checkin,
		SaveSchema.day(save, os.time()),
		Telemetry.played(player) or save.playSeconds,
		CheckinRules.firstAt(LiveFlags.isOn), -- (dailyGoal) a new save's first gift from the start
		joinedDay(save)
	)
	if player:GetAttribute(CheckinRules.READY_ATTRIBUTE) ~= ready then
		player:SetAttribute(CheckinRules.READY_ATTRIBUTE, ready)
	end
	if player:GetAttribute(CheckinRules.DAYS_ATTRIBUTE) ~= save.checkin.days then
		player:SetAttribute(CheckinRules.DAYS_ATTRIBUTE, save.checkin.days)
	end
	-- (dailyCards) when the next day's gift opens, by the same day count as the claim
	local nextAt = if LiveFlags.isOn(CheckinRules.CARDS_FLAG)
		then CheckinRules.nextAt(SaveSchema.day(save, os.time()), save.quests.tz)
		else nil
	if player:GetAttribute(CheckinRules.NEXT_ATTRIBUTE) ~= nextAt then
		player:SetAttribute(CheckinRules.NEXT_ATTRIBUTE, nextAt)
	end
	-- (checkinPlus) the week count and Lucky Hour's end, for Design's card
	local plus = plusOn()
	local week = if plus then CheckinRules.weekTimes(save.checkin.weeks) else nil
	if player:GetAttribute(CheckinRules.WEEK_ATTRIBUTE) ~= week then
		player:SetAttribute(CheckinRules.WEEK_ATTRIBUTE, week)
	end
	local left = save.checkin.lucky or 0
	local was = player:GetAttribute(CheckinRules.LUCKY_ATTRIBUTE)
	if plus and left > 0 then
		local untilAt = math.floor(Workspace:GetServerTimeNow() + left)
		-- set again only when it drifts, so the card's clock does not jump every look
		if type(was) ~= "number" or math.abs((was :: number) - untilAt) > 2 then
			player:SetAttribute(CheckinRules.LUCKY_ATTRIBUTE, untilAt)
		end
	elseif was ~= nil then
		player:SetAttribute(CheckinRules.LUCKY_ATTRIBUTE, nil)
	end
end

-- (groupAsk, issue 4507) Adds `seconds` of play of double wash coins to `player`, after any already running. False,
-- with nothing added, while the card does not run Lucky Hour.
function CheckinService.boost(player: Player, seconds: number): boolean
	local save = DataService.get(player)
	if save == nil or not plusOn() then
		return false
	end
	save.checkin.lucky = (save.checkin.lucky or 0) + seconds
	show(player)
	return true
end

-- Pays `reward` at week count `times` into the save. Also a live event's free bow (EventBowService, issue 1399), with
-- `source` "event" for analytics ("checkin" when nil).
function CheckinService.give(
	player: Player,
	save: SaveSchema.Save,
	reward: CheckinRules.Reward,
	times: number,
	source: string?
)
	local from = source or "checkin"
	local coins = CheckinRules.coinsFor(reward, times)
	local bow = reward.bow
	if reward.nextBow then
		-- (checkinPlus) the next bow tier not owned yet; with every tier owned, its worth in coins
		bow = CheckinRules.nextBow(BowRules.TIERS, save.bows)
		if bow == nil then
			coins += reward.worth or 0
		end
	end
	if bow and BowRules.TIER[bow] then
		if save.bows[bow] then
			coins += reward.worth or 0 -- already bought: what it is worth instead
		else
			save.bows[bow] = true
			save.bow = BowRules.best(save.bows) -- the tier in use is always the best one owned
			player:SetAttribute(BowRules.ATTRIBUTE, save.bow)
		end
	end
	local crate = reward.crate
	local count = math.max(1, reward.crates or 1)
	if crate and PetService.give(player, crate, count) then
		Telemetry.event(player, "crate_earned", count, { from })
	end
	-- (dailyRich) a sure pet; with pets off, its worth in coins
	local pet = reward.pet
	if pet then
		if LiveFlags.isOn(CrateRules.FLAG) and PetService.givePet(player, pet, 1, true) then
			Telemetry.event(player, "pet_earned", 1, { pet, from })
		else
			coins += reward.worth or 0
		end
	end
	if reward.lucky then
		save.checkin.lucky = (save.checkin.lucky or 0) + reward.lucky
	end
	-- (checkinBest) spa supplies: what does not fit is paid in coins by SupplyService; with spaSupplies off, all of
	-- it at each use's worth
	if reward.supplies then
		local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
		local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
		for _, supply in reward.supplies do
			local added, paid = SupplyService.give(player, supply.item, supply.uses)
			if added > 0 then
				Telemetry.event(player, "supply_earned", added, { supply.item, from })
			end
			if paid > 0 then
				-- SupplyService put these in the wallet already
				Telemetry.economy(
					player,
					"coins",
					"source",
					paid,
					save.coins,
					"Gameplay",
					"supply_over"
				)
			elseif added <= 0 then
				local info = SupplyRules.info(supply.item)
				coins += if info then info.worth * supply.uses else 0
			end
		end
	end
	-- (checkinBest) a saved Finish now; with finishNow off, its worth in coins
	if reward.credit then
		local BuildService = require(script.Parent:WaitForChild("BuildService")) :: any
		if BuildService.giveCredit(player, reward.credit) then
			Telemetry.event(player, "finish_credit_earned", reward.credit, { from })
		else
			coins += reward.worth or 0
		end
	end
	-- (cosmeticCrates) on top of a day's own gift, or a play gift or a town gift of its own
	if reward.cosmetic then
		local CosmeticCrateService =
			require(script.Parent:WaitForChild("CosmeticCrateService")) :: any
		if
			not CosmeticCrateService.give(player, reward.cosmetic, from)
			and CheckinRules.onlyCosmetic(reward)
		then
			coins += reward.worth or 0
		end
	end
	if coins > 0 then
		save.coins += coins
		WalletService.show(player)
		Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", from)
	end
end

local function onClaim(player: Player)
	if not LiveFlags.isOn(CheckinRules.FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local plus = plusOn()
	local best = bestOn()
	local times = CheckinRules.weekTimes(save.checkin.weeks) -- this card's count, before day 7 moves it on
	local day, reward, first = CheckinRules.claim(
		save.checkin,
		SaveSchema.day(save, os.time()),
		Telemetry.played(player) or save.playSeconds,
		plus,
		best,
		CheckinRules.firstAt(LiveFlags.isOn),
		joinedDay(save)
	)
	if day == nil or reward == nil then
		return
	end
	local week = if plus then times else 1
	if first then
		CheckinService.give(player, save, first, week) -- (dayTwoSure) day 1, never claimed, with day 2
	end
	CheckinService.give(player, save, reward, week)
	show(player)
	-- (switch spaSupplies, issue 1615) day 5 gives a Catnip Bubble Bomb on top; nothing with the switch off, and
	-- nothing with checkinBest, whose days pay what their cards show
	local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
	local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
	local supply: string? = if day == SupplyRules.CHECKIN_DAY and not best
		then SupplyService.reward(player, "checkin")
		else nil
	NetService.notice(
		player,
		-- (dayTwoSure) day 1's crate tells itself beside it (crateNotes); a crate in these words would make the pet's
		-- big pop-up a small note
		`Day {day}: {CheckinRules.claimedText(reward, week)}!{if supply then ` {supply}` else ""}`,
		nil,
		reward.pet -- (dailyRich) its face on the pop-up
	)
	Telemetry.event(player, "checkin_claimed", day)
end

local function onTimeZone(player: Player, rawHours: unknown)
	if not (LiveFlags.isOn(CheckinRules.FLAG) or LiveFlags.isOn(QUESTS_FLAG)) then
		return
	end
	local hours = Guard.int(rawHours, -12, 14)
	local save = DataService.get(player)
	if hours == nil or save == nil or save.quests.tz ~= nil then
		return -- saved once, never again
	end
	save.quests.tz = hours
	show(player)
end

function CheckinService.Init(_services: { [string]: any }) end

function CheckinService.Start()
	NetService.on("RequestCheckin", { perSecond = 1, burst = 2 }, onClaim)
	NetService.on("ReportTimeZone", { perSecond = 1, burst = 2 }, onTimeZone)
	DataService.onLoaded:Connect(function(player: Player)
		show(player)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CheckinRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				show(player)
			end
		end)
	for _, flag in
		{
			CheckinRules.PLUS_FLAG,
			CheckinRules.BEST_FLAG,
			CheckinRules.CARDS_FLAG,
			CheckinRules.SURE_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					show(player)
				end
			end)
	end
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(CHECK_SECONDS)
			local now = os.clock()
			local passed = now - last
			last = now
			for _, player in Players:GetPlayers() do
				-- (checkinPlus) Lucky Hour counts down while the player plays
				local save = DataService.get(player)
				if save and plusOn() and (save.checkin.lucky or 0) > 0 then
					save.checkin.lucky = CheckinRules.luckyLeft(save.checkin.lucky, passed)
				end
				show(player)
			end
		end
	end)
end

return CheckinService
