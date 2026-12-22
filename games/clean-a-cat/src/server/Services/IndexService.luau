--!strict
-- IndexService: the Cat Index stamps in the save (save.index) and the full set bonus (save.indexBonusPaid).
-- SpaService stamps Washed when a cat comes back clean and WindowService stamps Resident when a stray moves in.
-- The client only shows what the server sends (CatIndex). Behind the LiveFlags switch `catIndex`.
-- A special visitor's cat (CatRules.SPECIAL_CATS) is stamped on its own page: its notice counts the special cats
-- ("New special cat: Sherbet (2 of 10)") and it never counts toward the main set or its bonus.
--
-- Milestones (IndexMilestones, issues 1505 and 1506, with the switch indexMilestones on as well): rewards along each
-- rarity tab and the whole Index, some of them bonuses for good. The player claims a reached one with a tap
-- (RequestClaimIndex): the server checks the key, that the stamps reach it and that the save has not claimed it,
-- marks it in save.indexClaims and pays the coins and Cute crates. A permanent bonus is the claim itself; PetService
-- reads it with the pets' perks. The claims ride along with CatIndex. The old 100 coins for a full Index is not paid
-- while the switch is on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HiddenMarkRules = require(Shared:WaitForChild("HiddenMarkRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local IndexRules = require(Shared:WaitForChild("IndexRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local FLAG = "catIndex"

local IndexService = {}

local function isCat(name: string): boolean
	return CatRules.rarityOf(name) ~= nil
end

local function allCats(): { string }
	local cats = {}
	for _, rarity in CatRules.RARITIES do
		for _, name in CatRules.roster()[rarity] do
			table.insert(cats, name)
		end
	end
	return cats
end

-- (saveKeep) A stamp entry for a name that is no cat of this server's.
local function isStranger(name: string, entry: unknown): boolean
	return IndexRules.isStranger(name, entry, isCat)
end

local function milestonesOn(): boolean
	return LiveFlags.isOn(FLAG) and LiveFlags.isOn(IndexMilestones.FLAG)
end

-- (indexMilestones) The save's claimed milestones, read through a check and written back. (saveKeep) A claim of a
-- milestone this server does not have stays in the save; nothing here reads it.
local function claimsOf(save: any): { [string]: boolean }
	local claims = IndexMilestones.clean(save.indexClaims)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		SaveKeep.putBack(claims, save.indexClaims, IndexMilestones.isStranger)
	end
	save.indexClaims = claims
	return claims
end

-- (hiddenMarks) A found mark for a cat this server does not know.
local function isStrangerMark(name: string, found: unknown): boolean
	return HiddenMarkRules.isStranger(name, found, isCat)
end

-- Sends the whole index: { [cat]: { washed, resident } } for the stamped cats, with indexMilestones on the
-- claimed milestone keys, and with hiddenMarks on the cats whose hidden mark was found ({ [cat]: true }).
function IndexService.send(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local claims: { [string]: boolean }? = nil
	if milestonesOn() then
		claims = IndexMilestones.clean(save.indexClaims)
	end
	local marks: { [string]: boolean }? = nil
	if LiveFlags.isOn(HiddenMarkRules.FLAG) then
		marks = HiddenMarkRules.clean(save.indexMarks, isCat)
	end
	NetService.fire(player, "CatIndex", IndexRules.clean(save.index, isCat), claims, marks)
end

-- (hiddenMarks, issue 3094) Stamps `cat`'s hidden mark for the player, after a paid wash in which SpaService rolled
-- it. Only the server calls this; no remote reaches it. A new stamp is saved, sent and told once (no card with
-- switch stampQuiet). Returns true when the stamp is new.
function IndexService.stampMark(player: Player, cat: string): boolean
	if not LiveFlags.isOn(FLAG) or not LiveFlags.isOn(HiddenMarkRules.FLAG) or not isCat(cat) then
		return false
	end
	local mark = HiddenMarkRules.markOf(cat, CatRules.isSpecial)
	if mark == nil then
		return false
	end
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	local found = HiddenMarkRules.clean(save.indexMarks, isCat)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		-- (saveKeep) a mark of a cat this server does not know stays in the save as it is
		SaveKeep.putBack(found, save.indexMarks, isStrangerMark)
	end
	save.indexMarks = found
	if not HiddenMarkRules.stamp(found, cat) then
		return false
	end
	IndexService.send(player)
	if IndexRules.announces(LiveFlags.isOn(IndexRules.QUIET_FLAG)) then
		NetService.notice(
			player,
			`New Index stamp: {CatRules.displayName(cat)}'s hidden {string.lower(
				HiddenMarkRules.words(mark)
			)}`
		)
	end
	Telemetry.event(player, "hidden_mark", 1, { mark })
	return true
end

-- Stamps `cat` for the player. A new stamp is saved and sent; a full set of Washed stamps pays the bonus once.
-- Returns true when the stamp is new (the recap card's New! chip).
function IndexService.stamp(player: Player, cat: string, stamp: IndexRules.Stamp): boolean
	if not LiveFlags.isOn(FLAG) or not isCat(cat) then
		return false
	end
	local save = DataService.get(player)
	if save == nil then
		return false
	end
	-- Rewrite the index from its checked entries, so a broken entry never stays in the save.
	local index = IndexRules.clean(save.index, isCat)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		-- (saveKeep) a stamp for a cat this server does not know (a newer server's) stays in the save as it is.
		-- Everything here reads the index by the names of cats it knows, so it is never counted, shown or paid.
		SaveKeep.putBack(index, save.index, isStranger)
	end
	save.index = index
	if not IndexRules.stamp(index, cat, stamp) then
		return false
	end
	IndexService.send(player)
	local cats = allCats()
	local shown = CatRules.displayName(cat)
	-- a special visitor's cat has its own page and never counts toward the main set (issue 524)
	local set = if CatRules.isSpecial(cat) then CatRules.specialCats() else cats
	local count = `({IndexRules.washedCount(index, set)} of {#set})`
	-- (fewToasts, issue 1882, Derek 2026-12-06: "reduce these little popups especially remove the new cat name as it
	-- just adds bloat") no toast for a new cat in the Index: the wash result's New! chip and the Index button's
	-- mark already say it. A special visitor's cat and a Resident stamp are rare and keep theirs, until stampQuiet
	-- (issue 4022) takes every stamp's card away.
	local fewer = LiveFlags.isOn("fewToasts") and stamp == "washed" and set == cats
	if IndexRules.announces(LiveFlags.isOn(IndexRules.QUIET_FLAG)) and not fewer then
		NetService.notice(
			player,
			if stamp ~= "washed"
				then `{shown} got a Resident stamp`
				elseif set ~= cats then `New special cat: {shown} {count}`
				else `New in the Cat Index: {shown} {count}`
		)
	end
	-- (indexMilestones) the full Index's reward is a milestone the player claims, so the old 100 is not paid
	if not milestonesOn() and not save.indexBonusPaid and IndexRules.complete(index, cats) then
		save.indexBonusPaid = true
		save.coins += IndexRules.BONUS_COINS
		WalletService.show(player)
		NetService.notice(player, `Cat Index complete! +{IndexRules.BONUS_COINS} coins`)
		Telemetry.economy(
			player,
			"coins",
			"source",
			IndexRules.BONUS_COINS,
			save.coins,
			"Gameplay",
			"index_bonus"
		)
	end
	return true
end

-- (indexMilestones) One reached milestone paid: `key` must be a milestone of the roster in play, reached on the
-- save's own stamps and not claimed before; anything else pays nothing, so a reward pays once. Returns the reward
-- and the words of any supplies given on top, or nil when nothing was paid.
local function payMilestone(
	player: Player,
	save: any,
	index: { [string]: any },
	claims: { [string]: boolean },
	rawKey: unknown
): (IndexMilestones.Reward?, string?)
	local reward = IndexMilestones.claim(index, claims, CatRules.roster(), rawKey)
	if reward == nil then
		return nil, nil
	end
	local key = rawKey :: string
	local coins = reward.coins or 0
	if coins > 0 then
		save.coins += coins
		Telemetry.economy(
			player,
			"coins",
			"source",
			coins,
			save.coins,
			"Gameplay",
			"index_milestone"
		)
	end
	local crates = reward.crates or 0
	if crates > 0 then
		PetService.give(player, IndexMilestones.CRATE_KIND, crates)
		Telemetry.event(player, "crate_earned", crates, { "index" })
	end
	Telemetry.event(player, "index_milestone", 1, { key })
	-- (switch spaSupplies, issue 1615) the Common tab's half milestone gives Silk Ribbons on top; nothing with the
	-- switch off
	local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
	local supply: string? = nil
	if key == SupplyRules.MILESTONE_KEY then
		supply = require(script.Parent:WaitForChild("SupplyService")).reward(player, "milestone")
	end
	return reward, supply
end

-- (indexMilestones) The player's tap on a reached milestone.
local function onClaim(player: Player, rawKey: unknown)
	if not milestonesOn() or not IndexMilestones.isKey(rawKey) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local index = IndexRules.clean(save.index, isCat)
	local claims = claimsOf(save)
	local reward, supply = payMilestone(player, save, index, claims, rawKey)
	if reward == nil then
		return
	end
	local coins = reward.coins or 0
	local crates = reward.crates or 0
	if coins > 0 then
		WalletService.show(player)
	end
	local text = IndexMilestones.rewardText(reward, CrateRules.goodName())
	if supply then
		text = `{text}, {supply}`
	end
	NetService.notice(
		player,
		if reward.perk
				and coins == 0
				and crates == 0
			then `Cat Index bonus for good: {text}`
			else `Cat Index reward: {text}`
	)
	IndexService.send(player)
end

-- (claimAll, issue 2549) Every reached milestone not claimed yet, each with payMilestone's checks, into `haul`.
-- ClaimAllService sends the one notice.
function IndexService.claimAll(player: Player, haul: ClaimAllRules.Haul)
	if not milestonesOn() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local index = IndexRules.clean(save.index, isCat)
	local claims = claimsOf(save)
	local coinsPaid = false
	for _, milestone in IndexMilestones.list(CatRules.roster()) do
		if haul.count >= ClaimAllRules.MAX then
			break
		end
		local reward, supply = payMilestone(player, save, index, claims, milestone.key)
		if reward ~= nil then
			local coins = reward.coins or 0
			local rest = table.clone(reward)
			rest.coins = nil
			local words = IndexMilestones.rewardText(rest, CrateRules.goodName())
			if supply then
				words = if words == "" then supply else `{words}, {supply}`
			end
			ClaimAllRules.add(haul, coins, words)
			coinsPaid = coinsPaid or coins > 0
		end
	end
	if haul.count > 0 then
		if coinsPaid then
			WalletService.show(player)
		end
		IndexService.send(player)
	end
end

function IndexService.Init(_services: { [string]: any }) end

function IndexService.Start()
	NetService.on(IndexMilestones.REMOTE, { perSecond = 2, burst = 3 }, onClaim)
	DataService.onLoaded:Connect(function(player: Player)
		if LiveFlags.isOn(FLAG) then
			IndexService.send(player)
		end
	end)
	for _, flag in { FLAG, IndexMilestones.FLAG, HiddenMarkRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				if LiveFlags.isOn(FLAG) then
					for _, player in game:GetService("Players"):GetPlayers() do
						IndexService.send(player)
					end
				end
			end)
	end
end

return IndexService
