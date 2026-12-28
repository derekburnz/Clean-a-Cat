--!strict
-- AchievementService: tiered achievements (AchievementRules, issue 2184). Behind the LiveFlags switch achievements.
-- Counts, only on the server and only while the switch is on: each customer's cat washed by hand (SpaService.washed:
-- its facts for the wash, great wash, very dirty and bow tracks), coins earned in play (Telemetry.onEconomy, coin
-- sources other than purchases and these rewards) and crates opened (the crate_opened event). The counts live in
-- save.achievements. The card opens at AchievementRules.isOpen's play time (the Player attribute AchievementsOpen), and
-- from then on the client may ask for one thing, a claim (CLAIM_REMOTE: a track key): the server checks the tier is
-- reached and not claimed, marks it, pays its coins (and crate) and fires `claimed` for the CatPass points. The
-- card's rows go to the client as STATE_REMOTE, and the HUD button's red "!" shows while a tier waits. Nothing
-- opens by itself and no notice pops when a tier is reached.
-- (switch achievementTitles, TitleRules) Claimed tiers 3, 5 and 7 unlock titles. The card's second list is the
-- titles; WEAR_REMOTE (a title key, or "" for none) wears an owned one. The worn title goes on the Player attribute
-- SpaTitle for every client's spa sign, and the titles' perks reach play through PetService.perks (PetService.show
-- tells the perk readers to look again).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AchievementRules = require(Shared:WaitForChild("AchievementRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local TitleRules = require(Shared:WaitForChild("TitleRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local OPEN_CHECK_SECONDS = 5 -- how often a closed card looks at the play time again
local AWARDS_FULL_FLAG = "awardsFull" -- (issue 3790) the rows are sent again once the switches are read
local SKU = "achievement" -- the economy sku of these rewards, never counted as coins earned

local AchievementService = {}

-- Fires when a tier is claimed: (player, tier). For the CatPass points (CatPassService, source "achieve").
AchievementService.claimed = (require(Shared:WaitForChild("Signal")) :: any).new()

local function on(): boolean
	return LiveFlags.isOn(AchievementRules.FLAG)
end

local function titlesOn(): boolean
	return on() and LiveFlags.isOn(TitleRules.FLAG)
end

-- The worn title's key, owned and known, or nil.
local function wornOf(save: SaveSchema.Save, record: AchievementRules.Record): string?
	if not titlesOn() then
		return nil
	end
	local raw = (save :: any).achievements
	return TitleRules.cleanWorn(
		if type(raw) == "table" then raw.worn else nil,
		record,
		LiveFlags.isOn
	)
end

-- The SpaTitle attribute in step with the save.
local function showTitle(player: Player, save: SaveSchema.Save, record: AchievementRules.Record)
	local worn = wornOf(save, record)
	if player:GetAttribute(TitleRules.ATTRIBUTE) ~= worn then
		player:SetAttribute(TitleRules.ATTRIBUTE, worn)
	end
end

-- The save's record, clean, and a function that writes it back. The raw tables stay in the save, so the keys of a
-- newer server's tracks in them are kept.
local function recordOf(save: SaveSchema.Save): (AchievementRules.Record, () -> ())
	local data = save :: any
	local raw = data.achievements
	if type(raw) ~= "table" then
		raw = {}
		data.achievements = raw
	end
	if type(raw.counts) ~= "table" then
		raw.counts = {}
	end
	if type(raw.tiers) ~= "table" then
		raw.tiers = {}
	end
	local record = AchievementRules.clean(raw)
	return record,
		function()
			for key, count in record.counts do
				raw.counts[key] = count
			end
			for key, tier in record.tiers do
				raw.tiers[key] = tier
			end
		end
end

local function isOpen(player: Player): boolean
	return player:GetAttribute(AchievementRules.OPEN_ATTRIBUTE) == true
end

local function send(player: Player, record: AchievementRules.Record)
	local save = DataService.get(player)
	if save then
		showTitle(player, save, record)
	end
	if not isOpen(player) or save == nil then
		return
	end
	local waiting = AchievementRules.waiting(record, LiveFlags.isOn)
	local shown = if waiting > 0 then waiting else nil
	if player:GetAttribute(AchievementRules.WAITING_ATTRIBUTE) ~= shown then
		player:SetAttribute(AchievementRules.WAITING_ATTRIBUTE, shown)
	end
	local titles = if titlesOn()
		then TitleRules.entries(record, wornOf(save, record), LiveFlags.isOn)
		else nil
	NetService.fire(
		player,
		AchievementRules.STATE_REMOTE,
		AchievementRules.rows(record, LiveFlags.isOn),
		titles
	)
end

-- Whether the player's card is open, keeping AchievementsOpen up to date (nil while closed or the switch is off).
local function opened(player: Player, save: SaveSchema.Save): boolean
	local open = on()
		and AchievementRules.isOpen(Telemetry.played(player) or save.playSeconds, LiveFlags.isOn)
	local shown = if open then true else nil
	if player:GetAttribute(AchievementRules.OPEN_ATTRIBUTE) ~= shown then
		player:SetAttribute(AchievementRules.OPEN_ATTRIBUTE, shown)
		if not open then
			player:SetAttribute(AchievementRules.WAITING_ATTRIBUTE, nil)
			player:SetAttribute(TitleRules.ATTRIBUTE, nil)
		else
			send(player, (recordOf(save)))
		end
	end
	return open
end

-- Counts `amounts` (track key to amount) for the player. Tracks whose switch is off count nothing.
local function count(player: Player, amounts: { [string]: number })
	if not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local record, write = recordOf(save)
	local changed = false
	local newlyReady = false
	for key, amount in amounts do
		local t = AchievementRules.get(key)
		if t and amount > 0 and AchievementRules.shown(t, LiveFlags.isOn) then
			newlyReady = AchievementRules.add(record, key, amount) or newlyReady
			changed = true
		end
	end
	if not changed then
		return
	end
	write()
	if newlyReady then
		Telemetry.event(player, "achievement_ready", 1)
	end
	send(player, record)
end

local function onWashed(player: Player, facts: { [string]: number })
	local amounts: { [string]: number } = {}
	for key, fact in AchievementRules.WASH_FACTS do
		local value = facts[fact]
		if type(value) == "number" and value > 0 then
			amounts[key] = value
		end
	end
	count(player, amounts)
end

local function onEconomy(
	player: Player,
	currency: string,
	flow: "source" | "sink",
	transactionType: string,
	sku: string,
	amount: number
)
	if currency ~= "coins" or flow ~= "source" or transactionType == "IAP" or sku == SKU then
		return
	end
	if type(amount) == "number" and amount > 0 then
		count(player, { coins = amount })
	end
end

local function onEvent(player: Player, name: string, value: number?)
	if name == "crate_opened" then
		count(player, { crates = value or 1 })
	end
end

-- The name of the crate payTier gave: a pet crate's kind, or the Cosmetic Crate's.
local function crateName(kind: string): string
	return if kind == CosmeticCrateRules.KIND
		then CosmeticCrateRules.NAME
		else CrateRules.nameOf(kind)
end

-- One tier of `key` paid when it is ready: marks it, pays its coins (and crate) and fires `claimed`. Returns the
-- coins, the title it unlocked (nil when none, or titles off) and, with claimWords on (issue 4466), the kind of crate
-- given, for the notice; or nil when nothing was ready.
local function payTier(
	player: Player,
	save: any,
	record: AchievementRules.Record,
	write: () -> (),
	key: string
): (number?, TitleRules.Title?, string?)
	local tier, reward = AchievementRules.claim(record, key, LiveFlags.isOn)
	if tier == nil or reward == nil then
		return nil, nil, nil
	end
	write()
	local coins = reward.coins
	local crate: string? = nil
	if reward.crate then
		if PetService.give(player, reward.crate, 1) then
			Telemetry.event(player, "crate_earned", 1, { SKU })
			crate = if LiveFlags.isOn(ClaimAllRules.WORDS_FLAG) then reward.crate else nil
		else
			coins += AchievementRules.COINS_STEP * AchievementRules.CRATE_EVERY -- pets off: its worth in coins
		end
	end
	if reward.cosmetic then
		-- (cosmeticCrates) no other crate comes on these tiers (AchievementRules.reward)
		local CosmeticCrateService =
			require(script.Parent:WaitForChild("CosmeticCrateService")) :: any
		if CosmeticCrateService.give(player, reward.cosmetic, SKU) then
			crate = CosmeticCrateRules.KIND
		end
	end
	save.coins += coins
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", SKU)
	Telemetry.event(player, "achievement_claim", tier, { key })
	local unlocked: TitleRules.Title? = nil
	for _, t in TitleRules.TITLES do
		if t.track == key and t.tier == tier then
			unlocked = t
		end
	end
	AchievementService.claimed:Fire(player, tier)
	return coins, if titlesOn() then unlocked else nil, crate
end

local function onClaim(player: Player, rawKey: unknown, ...: unknown)
	if select("#", ...) > 0 or not on() or not isOpen(player) then
		return
	end
	local key = Guard.id(rawKey)
	local save = DataService.get(player)
	if key == nil or save == nil or AchievementRules.get(key) == nil then
		return
	end
	local record, write = recordOf(save)
	local coins, unlocked, crate = payTier(player, save, record, write, key)
	if coins == nil then
		return
	end
	WalletService.show(player)
	if crate then
		-- (claimWords) "+500 coins! A Bubble Crate. New title: Bubble Pro", with the crate's own picture
		local text = `+{coins} coins! A {crateName(crate)}`
		if unlocked then
			text = `{text}. New title: {unlocked.name}`
			PetService.show(player) -- its perk counts now
		end
		NetService.notice(
			player,
			text,
			"info",
			if crate == CosmeticCrateRules.KIND
				then CosmeticCrateRules.ICON
				else CrateRules.icon(crate, LiveFlags.isOn)
		)
	elseif unlocked then
		NetService.notice(player, `+{coins} coins! New title: {unlocked.name}`, "info", "Crown")
		PetService.show(player) -- its perk counts now
	else
		NetService.notice(player, `+{coins} coins!`, "info", "Coins")
	end
	send(player, record)
end

-- (claimAll, issue 2549) Every ready tier of every shown track, each with payTier's checks, into `haul`; tiers of
-- one track in order. ClaimAllService sends the one notice. The card must be open, as for a single claim.
function AchievementService.claimAll(player: Player, haul: ClaimAllRules.Haul)
	local save = DataService.get(player)
	if save == nil or not on() or not isOpen(player) then
		return
	end
	local record, write = recordOf(save)
	local titled = false
	for _, t in AchievementRules.TRACKS do
		while haul.count < ClaimAllRules.MAX do
			local coins, unlocked, crate = payTier(player, save, record, write, t.key)
			if coins == nil then
				break
			end
			local title: string? = if unlocked then `New title: {unlocked.name}` else nil
			if crate then
				local words = `a {crateName(crate)}` -- (claimWords)
				title = if title then `{words}, {title}` else words
			end
			ClaimAllRules.add(haul, coins, title)
			titled = titled or unlocked ~= nil
		end
	end
	if haul.count > 0 then
		WalletService.show(player)
		if titled then
			PetService.show(player)
		end
		send(player, record)
	end
end

local function onWear(player: Player, rawKey: unknown, ...: unknown)
	if select("#", ...) > 0 or not titlesOn() or not isOpen(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil or type(rawKey) ~= "string" or #rawKey > 32 then
		return
	end
	local record, write = recordOf(save)
	local worn: string? = nil
	if rawKey ~= "" then
		worn = TitleRules.cleanWorn(rawKey, record, LiveFlags.isOn)
		if worn == nil then
			return -- unknown or not owned
		end
	end
	write()
	local raw = (save :: any).achievements
	if raw.worn == worn then
		return
	end
	raw.worn = worn
	Telemetry.event(player, "title_worn", 1, { worn or "none" })
	PetService.show(player) -- the worn bonus moves
	send(player, record)
end

local function checkAll()
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save then
			opened(player, save)
		end
	end
end

function AchievementService.Init(_services: { [string]: any }) end

function AchievementService.Start()
	NetService.on(AchievementRules.CLAIM_REMOTE, { perSecond = 3, burst = 6 }, onClaim)
	NetService.on(TitleRules.WEAR_REMOTE, { perSecond = 2, burst = 4 }, onWear)
	SpaService.washed:Connect(onWashed)
	Telemetry.onEconomy(onEconomy)
	Telemetry.onEvent(onEvent)
	DataService.onLoaded:Connect(function(player: Player, save)
		opened(player, save)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AchievementRules.FLAG)
		:Connect(checkAll)
	-- (awardsEarly, issue 4296) the opening time moves with its switch
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. AchievementRules.EARLY_FLAG)
		:Connect(checkAll)
	-- (achievementTitles) the titles list and the sign come and go with their switch
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TitleRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save then
					send(player, (recordOf(save)))
					PetService.show(player)
				end
			end
		end)
	-- (awardsFull, issue 3790, Derek 2026-12-21: "quests seem to have achivements missing at start for some reason")
	-- the rows went out as the save loaded, which can be before this server read the switches: a track behind one
	-- (crates, dirty, bows) read as off and was left out until the next wash or claim sent the list again. Send it
	-- again to every open player once the switches are read and whenever a track's switch changes.
	local function resendAll()
		if not (LiveFlags.isOn(AWARDS_FULL_FLAG) and on()) then
			return
		end
		for _, player in Players:GetPlayers() do
			local save = DataService.get(player)
			if save and isOpen(player) then
				send(player, (recordOf(save)))
			end
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.READ_ATTRIBUTE):Connect(function()
		task.defer(resendAll)
	end)
	-- (cosmeticCrates) what the next tiers give changes with it
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CosmeticCrateRules.FLAG)
		:Connect(function()
			task.defer(resendAll)
		end)
	local watched: { [string]: boolean } = {}
	for _, t in AchievementRules.TRACKS do
		local flag = t.flag
		if flag and not watched[flag] then
			watched[flag] = true
			ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
				:Connect(function()
					task.defer(resendAll)
				end)
		end
	end
	task.spawn(function()
		while true do
			task.wait(OPEN_CHECK_SECONDS)
			if on() then
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save and not isOpen(player) then
						opened(player, save)
					end
				end
			end
		end
	end)
end

return AchievementService
