--!strict
-- PetService: crates and pets on the server (CrateRules, issues 511 and 512). The player opens a crate they hold with
-- their own tap (RequestOpenCrate): the pet is rolled from the crate's shown chance list, saved, and sent back for the
-- reveal (CrateOpened). Pets go beside the player or a worker (RequestPlacePet) and three of the same fuse into a star
-- up (RequestFusePets); the server checks every pet in a request belongs to the player. Crates held show as the Player
-- attributes Crates_<kind>, the pet in each slot as Pet_<slot> = "<kind>:<star>" (every client draws them), and the
-- whole pen goes to the owner as Pets after every change. The pets in the pen play in the finished Garden
-- (StationService.refreshGarden).
-- Coins never buy a crate. The Robux crate is issue 514, behind PolicyService.
-- Behind the LiveFlags switch `pets`, off by default.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local FuseAllRules = require(Shared:WaitForChild("FuseAllRules"))
local FuseSlotRules = require(Shared:WaitForChild("FuseSlotRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local IndexMilestones = require(Shared:WaitForChild("IndexMilestones"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OpenAllRules = require(Shared:WaitForChild("OpenAllRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local LikeAskService = require(script.Parent:WaitForChild("LikeAskService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local RareShoutService = require(script.Parent:WaitForChild("RareShoutService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local SECOND_PASS = "SecondPetSlot" -- Passes key: a second slot for the player and every worker (issue 518)

local PetService = {}

-- Fires (player, count) when crates are opened: one, or many at once with Open all (crateOpenAll). For the "Open 3
-- crates" goal (goalVariety).
PetService.opened = (require(Shared:WaitForChild("Signal")) :: any).new()

local random = Random.new()
local MAX_PET_ID = 1_000_000_000
local SLOT_PATTERN = "^%a+%d?$" -- "player" or a worker id plus its slot number

local function nextNumber(): number
	return random:NextNumber()
end

local function second(player: Player): boolean
	return PassService.owns(player, SECOND_PASS)
end

-- fn(player) after each PetService.show: the player's pets or slots may have changed (HotelService's desk follows
-- the last spare pet, switch hotelPets).
local showHooks: { (player: Player) -> () } = {}
function PetService.onShow(fn: (player: Player) -> ())
	table.insert(showHooks, fn)
end

-- Every crate count, every slot's pet, and the pen for the owner.
function PetService.show(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	for _, kind in CrateRules.KINDS do
		player:SetAttribute(CrateRules.CRATE_ATTRIBUTE_PREFIX .. kind, save.crates[kind] or 0)
		-- (crateTypes) crates until the luck counter's sure Epic or better
		local luck = if CrateRules.hasLuck(kind)
			then CrateRules.luckLeft((save.crateLuck or {})[kind])
			else nil
		player:SetAttribute(CrateRules.LUCK_ATTRIBUTE_PREFIX .. kind, luck)
	end
	local inSlot: { [string]: string } = {}
	for _, pet in save.pets do
		if pet.slot then
			inSlot[pet.slot] = `{pet.kind}:{pet.star}`
		end
	end
	-- every slot the save could have, so a second slot's pet goes from view when the pass no longer counts
	local counts = CrateRules.slots(save, second(player))
	for _, slot in CrateRules.slots(save, true) do
		local value = if table.find(counts, slot) then inSlot[slot] else nil
		player:SetAttribute(CrateRules.PET_ATTRIBUTE_PREFIX .. slot, value)
	end
	if LiveFlags.isOn(CrateRules.FLAG) then
		NetService.fire(player, "Pets", save.pets)
	end
	-- the pets in the pen play in the finished Garden (GardenRules, issue 515)
	StationService.refreshGarden(player)
	for _, hook in showHooks do
		task.spawn(hook, player)
	end
end

-- Adds `count` crates of `kind` to the player's save (quests, the check in card, a special visitor) and shows them.
function PetService.give(player: Player, kind: string, count: number): boolean
	local save = DataService.get(player)
	local clean = CrateRules.cleanKind(kind)
	if save == nil or clean == nil or count <= 0 then
		return false
	end
	save.crates[clean] = (save.crates[clean] or 0) + count
	PetService.show(player)
	return true
end

-- Adds one pet of `kind` at `star` to the player's pen: a fixed pet from no crate (the CatPass season pet). False
-- for a kind that is not a pet, or with no save. `beside`: (dailyRich) it goes straight beside the player when their own
-- slot is free, as a pet from a crate does.
function PetService.givePet(player: Player, kind: string, star: number, beside: boolean?): boolean
	local save = DataService.get(player)
	if save == nil or CrateRules.rarityOf(kind) == nil then
		return false
	end
	local slot: string? = if beside then CrateRules.PLAYER_SLOT else nil
	for _, other in save.pets do
		if other.slot == slot then
			slot = nil
			break
		end
	end
	table.insert(save.pets, {
		id = save.nextPetId,
		kind = kind,
		star = math.clamp(math.floor(star), 1, CrateRules.MAX_STAR),
		slot = slot,
	})
	save.nextPetId += 1
	PetService.show(player)
	return true
end

-- How much the player's own pets add to their tips (switch pets): 0.05 is +5%.
function PetService.playerBoost(player: Player): number
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CrateRules.FLAG) then
		return 0
	end
	return CrateRules.boostOf(save.pets, CrateRules.playerSlots(second(player)))
end

-- What the pets beside the player add beyond tips (switch petPerks with pets, issue 1504): rarer customers,
-- patience, hand speed and helper speed, together with the Cat Index's permanent bonuses (switch indexMilestones
-- with catIndex, issue 1506), each kind under the cap the two share (PerkRules.total). `tips` is the Index's tip
-- bonus alone: the pets' own tips are playerBoost, as before. All 0 with the switches off.
-- (christmasEvent, issue 2051) What the Winter Bells items the player owns add, by perk; empty with the switch off.
-- Owned items keep their buffs after the event ends (spec), while the switch stays on.
-- (collectionBonus, issue 2191) With that switch on no item has a buff of its own: the collection bonus counts them.
local function christmasBuffs(save: any): { [string]: number }
	if not LiveFlags.isOn(ChristmasRules.FLAG) or LiveFlags.isOn(CollectionRules.FLAG) then
		return {}
	end
	-- (issue 2235) an item from a Robux roll gives no buff either: luck is never sold
	local owned = ChristmasRules.cleanOwned(save.bellsItems)
	return ChristmasRules.buffs(
		ChristmasRules.earnedOwned(owned, ChristmasRules.cleanSources(save.bellsSource))
	)
end

-- (achievementTitles with achievements, issue 2184) What the achievement titles the player owns add, by perk: a
-- small share for each, a bigger one for the worn title. Empty with either switch off. Required here to spare top
-- level locals.
local function titleBuffs(save: any): { [string]: number }
	local TitleRules = require(Shared:WaitForChild("TitleRules")) :: any
	if not LiveFlags.isOn(TitleRules.FLAG) or not LiveFlags.isOn("achievements") then
		return {}
	end
	local AchievementRules = require(Shared:WaitForChild("AchievementRules")) :: any
	local raw = save.achievements
	local record = AchievementRules.clean(raw)
	local worn =
		TitleRules.cleanWorn(if type(raw) == "table" then raw.worn else nil, record, LiveFlags.isOn)
	return TitleRules.perks(record, worn, LiveFlags.isOn)
end

-- (christmasEvent) The share Winter Bells items add to a hand wash's coins (their washCoins buffs).
function PetService.washCoins(player: Player): number
	local save = DataService.get(player)
	return if save then christmasBuffs(save).washCoins or 0 else 0
end

function PetService.perks(player: Player): PerkRules.Perks
	local save = DataService.get(player)
	if save == nil then
		return PerkRules.none()
	end
	local petsOn = LiveFlags.isOn(CrateRules.FLAG) and LiveFlags.isOn(PerkRules.FLAG)
	local index: PerkRules.Perks? = nil
	if LiveFlags.isOn("catIndex") and LiveFlags.isOn(IndexMilestones.FLAG) then
		index = IndexMilestones.bonuses(IndexMilestones.clean(save.indexClaims))
	end
	-- (christmasEvent) the items' rarer, patience and helper speed join the Index's, under the same caps
	-- (achievementTitles) the titles' perks join them, under the same caps
	local xmas = table.clone(christmasBuffs(save))
	for perk, share in titleBuffs(save) do
		xmas[perk] = (xmas[perk] or 0) + share
	end
	if next(xmas) ~= nil then
		local more = table.clone(index or PerkRules.none()) :: any
		for _, perk in PerkRules.EXTRA do
			more[perk] += xmas[perk] or 0
		end
		more.tips += xmas.tips or 0
		index = more
	end
	-- (collectionBonus, issue 2191) every cosmetic that counts adds luck, under the same caps, whatever
	-- christmasEvent says: the bonus stays after the event
	if LiveFlags.isOn(CollectionRules.FLAG) then
		local share = CollectionRules.share(
			CollectionRules.count(save.bellsItems, save.catPass, save.bellsSource)
		)
		if share > 0 then
			local more = table.clone(index or PerkRules.none())
			more.rarer += share
			index = more
		end
	end
	-- (bedCat, issue 5185) the cat on the spa's bed adds its one small bonus, under the same caps
	local BedCatRules = require(Shared:WaitForChild("BedCatRules")) :: any
	if LiveFlags.isOn(BedCatRules.FLAG) then
		index = BedCatRules.add(index, save.bedCat)
	end
	if not petsOn and index == nil then
		return PerkRules.none()
	end
	-- (crateKinds) a Royal pet's luck counts from any slot that counts now, a helper's too
	local total = PerkRules.total(
		if petsOn then save.pets else {},
		CrateRules.playerSlots(second(player)),
		index,
		nil,
		CrateRules.slots(save, second(player))
	)
	total.tips = if index then index.tips else 0
	return total
end

-- (snowCrate, issue 2673) The share more bells the player's Snow pets add to each task while a winter event runs,
-- from any slot that counts, at most CrateRules.BELLS_CAP (PerkRules.bells). 0 with pets off or no event.
function PetService.bellsShare(player: Player): number
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CrateRules.FLAG) then
		return 0
	end
	return PerkRules.bells(save.pets, CrateRules.slots(save, second(player)))
end

-- (crateKinds, with pets and petPerks) How much faster helper `id` washes for the Garden pets beside them.
function PetService.workerSpeed(player: Player, id: string): number
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CrateRules.FLAG) or not LiveFlags.isOn(PerkRules.FLAG) then
		return 0
	end
	return PerkRules.workerSpeed(save.pets, CrateRules.workerSlots(id, second(player)))
end

-- How much worker `id`'s pets add to their pay (switch pets), capped at CrateRules.PET_CAP.
function PetService.workerBoost(player: Player, id: string): number
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CrateRules.FLAG) then
		return 0
	end
	return CrateRules.boostOf(
		save.pets,
		CrateRules.workerSlots(id, second(player)),
		CrateRules.petCap()
	)
end

local function onOpen(player: Player, rawKind: unknown)
	local kind = CrateRules.cleanKind(rawKind)
	local save = DataService.get(player)
	if not LiveFlags.isOn(CrateRules.FLAG) or kind == nil or save == nil then
		return
	end
	local pet = CrateRules.open(save, kind, nextNumber)
	if pet == nil then
		NetService.notice(player, "No crate to open", "warning")
		return
	end
	NetService.fire(player, "CrateOpened", kind, { id = pet.id, kind = pet.kind, star = pet.star })
	PetService.opened:Fire(player) -- (goalVariety, issue 3365) GuideService counts it
	local rarity = CrateRules.rarityOf(pet.kind) or "Common"
	Telemetry.event(player, "crate_opened", 1, { kind :: string, rarity :: string }) -- (issue 530)
	local power = PerkRules.lines(pet.kind, pet.star)[1]
	if power and (CrateRules.POWERS[pet.kind] or CrateRules.boost(pet.kind, pet.star) <= 0) then
		-- (crateKinds) a Garden or Royal pet: its one power in its own words ("+8% faster wash"); (issue 3873) a Snow
		-- pet in a winter event: "+20% bells", never "+0%"
		NetService.notice(player, `You got {pet.kind}! {rarity}, {power}`)
	else
		local where = if pet.slot == CrateRules.PLAYER_SLOT
			then "on your tips"
			else "when it sits beside you or a helper"
		NetService.notice(
			player,
			`You got {pet.kind}! {rarity}, +{math.floor(
				CrateRules.boost(pet.kind, pet.star) * 100 + 0.5
			)}% {where}`
		)
	end
	PetService.show(player)
	RareShoutService.found(player, pet.kind, "pet") -- (rareShout, issue 2057) a Legendary: a banner on every server
	LikeAskService.moment(player, "crate")
end

-- The pet crates `player` holds, every kind together.
function PetService.cratesHeld(player: Player): number
	local save = DataService.get(player)
	local total = 0
	if save and LiveFlags.isOn(CrateRules.FLAG) then
		for _, kind in CrateRules.KINDS do
			total += save.crates[kind] or 0
		end
	end
	return total
end

-- (crateOpenAll, issue 4589) Opens up to `most` of the pet crates `player` holds, each as onOpen does. Returns what came
-- out, one entry a kind of pet, and how many were opened. OpenAllService tells the player, in one summary.
function PetService.openAll(player: Player, most: number): ({ OpenAllRules.PetGot }, number)
	local save = DataService.get(player)
	if save == nil or not LiveFlags.isOn(CrateRules.FLAG) then
		return {}, 0
	end
	local owned: { [string]: boolean } = {}
	for _, pet in save.pets do
		owned[pet.kind] = true
	end
	local got: { string } = {}
	local tally: { [string]: { [string]: number } } = {} -- by crate kind, then rarity
	for _, kind in CrateRules.KINDS do
		while #got < most do
			local pet = CrateRules.open(save, kind, nextNumber)
			if pet == nil then
				break
			end
			table.insert(got, pet.kind)
			local rarity = CrateRules.rarityOf(pet.kind) or "Common"
			local byRarity = tally[kind] or {}
			tally[kind] = byRarity
			byRarity[rarity] = (byRarity[rarity] or 0) + 1
		end
	end
	if #got == 0 then
		return {}, 0
	end
	PetService.opened:Fire(player, #got)
	for kind, byRarity in tally do
		for rarity, count in byRarity do
			Telemetry.event(player, "crate_opened", count, { kind, rarity })
		end
	end
	PetService.show(player)
	local pets = OpenAllRules.group(got, owned)
	for _, pet in pets do
		RareShoutService.found(player, pet.kind, "pet") -- one banner at most: it keeps a player's shouts apart
	end
	LikeAskService.moment(player, "crate")
	return pets, #got
end

-- (switch hotelPets) The ids of the save's pets asleep in the Cat Hotel: away until checkout, so not placed or fused.
-- The second list is the ones of them out on an expedition, so a refusal says where the pet is (issue 3861).
local function petsAway(save: any): ({ [number]: boolean }, { [number]: boolean })
	local hotel = save.hotel
	local out =
		HotelRules.away(HotelRules.cleanStays(if type(hotel) == "table" then hotel.stays else nil))
	-- (hotelExpeditions) a pet on an expedition is away too, until its crew checks in. Only while the switch is on: off
	-- for rollback, a crew cannot check in, so its pets are home again rather than locked out (issue 3565)
	local trips: { [number]: boolean } = {}
	if ExpeditionRules.on(LiveFlags.isOn) then
		trips = ExpeditionRules.away(ExpeditionRules.clean(save.expeditions))
		for id in trips do
			out[id] = true
		end
	end
	return out, trips
end

local function onPlace(player: Player, rawId: unknown, rawSlot: unknown)
	local id = Guard.int(rawId, 1, MAX_PET_ID)
	local save = DataService.get(player)
	if not LiveFlags.isOn(CrateRules.FLAG) or id == nil or save == nil then
		return
	end
	local slot: string? = nil
	if rawSlot ~= nil then
		local text = Guard.text(rawSlot, 16)
		if text == nil or not string.match(text, SLOT_PATTERN) then
			return
		end
		slot = text
	end
	local away, trips = petsAway(save)
	if slot ~= nil and away[id] then
		NetService.notice(
			player,
			if trips[id]
				then "That pet is out on an expedition"
				else "That pet is asleep in the Cat Hotel",
			"warning"
		)
		return
	end
	if CrateRules.place(save, id, slot, second(player), away) then
		PetService.show(player)
	end
end

-- (switch equipBestBatch, issue 3384) Equip Best in one call: every move checked as onPlace checks it, all applied in
-- order, one list sent back (a call per move spent the place limit, two a second, and the window redrew for each).
local MAX_BEST_MOVES = 8
local function onEquipBest(player: Player, rawMoves: unknown)
	local save = DataService.get(player)
	if
		not LiveFlags.isOn(CrateRules.FLAG)
		or not LiveFlags.isOn("equipBest")
		or not LiveFlags.isOn("equipBestBatch")
		or save == nil
		or type(rawMoves) ~= "table"
	then
		return
	end
	local list = rawMoves :: { any }
	if #list > MAX_BEST_MOVES then
		return
	end
	local away = petsAway(save)
	local changed = false
	-- walk the array part only: a generic loop would also walk any hash keys sent, past the cap (issue 3565)
	for i = 1, #list do
		local raw = list[i]
		if type(raw) ~= "table" then
			continue
		end
		local id = Guard.int(raw.id, 1, MAX_PET_ID)
		local text = Guard.text(raw.slot, 16)
		if id == nil or text == nil or not string.match(text, SLOT_PATTERN) then
			continue
		end
		if away[id] then
			continue
		end
		if CrateRules.place(save, id, text, second(player), away) then
			changed = true
		end
	end
	if changed then
		PetService.show(player)
	end
end

-- (switch fuseSlots) The slots with a pet before a fuse, nil with the switch off; and after it, the best pet in the pen
-- into each slot whose pet the fuse used up (FuseSlotRules).
local function heldNow(save: any): { [string]: boolean }?
	return if LiveFlags.isOn(FuseSlotRules.FLAG) then FuseSlotRules.held(save.pets) else nil
end

local function refillSlots(
	player: Player,
	save: any,
	held: { [string]: boolean }?,
	away: { [number]: boolean }
)
	if held then
		FuseSlotRules.refill(save, held, second(player), away)
	end
end

local function onFuse(player: Player, rawA: unknown, rawB: unknown, rawC: unknown)
	local save = DataService.get(player)
	local a, b, c =
		Guard.int(rawA, 1, MAX_PET_ID),
		Guard.int(rawB, 1, MAX_PET_ID),
		Guard.int(rawC, 1, MAX_PET_ID)
	if not LiveFlags.isOn(CrateRules.FLAG) or save == nil or a == nil or b == nil or c == nil then
		return
	end
	local away, trips = petsAway(save)
	if away[a] or away[b] or away[c] then
		NetService.notice(
			player,
			if trips[a]
					or trips[b]
					or trips[c]
				then "A pet out on an expedition can't be fused yet"
				else "A pet asleep in the Cat Hotel can't be fused yet",
			"warning"
		)
		return
	end
	local held = heldNow(save)
	local fused = CrateRules.fuse(save, { a, b, c }, away)
	if fused == nil then
		NetService.notice(player, "Fuse three of the same pet at the same star", "warning")
		return
	end
	refillSlots(player, save, held, away)
	NetService.fire(player, "PetFused", { id = fused.id, kind = fused.kind, star = fused.star })
	NetService.done(player, `{fused.kind} is star {fused.star}`) -- (quietNotices) the fuse screen shows it
	PetService.show(player)
end

-- (switch fuseAll, issue 3519) Fuse all: the plan is worked out again from the save (FuseAllRules.plan, the pets away
-- left out) and made only when its sig is the one the player's confirm showed, so a pet got, placed or fused since
-- the confirm opened never makes a fuse they did not see. Each fuse goes through CrateRules.fuse, which checks it.
local MAX_STAR_UPS = 4 -- PetFused moments sent back: the best pets made, so the world's sparkles stay few
local function onFuseAll(player: Player, rawSig: unknown)
	local save = DataService.get(player)
	if
		not LiveFlags.isOn(CrateRules.FLAG)
		or not LiveFlags.isOn(FuseAllRules.FLAG)
		or save == nil
		or type(rawSig) ~= "string"
		or #rawSig == 0
		or #rawSig > FuseAllRules.MAX_SIG
	then
		return
	end
	local away = petsAway(save)
	local plan = FuseAllRules.plan(save.pets, away)
	if plan.fuses == 0 or plan.sig ~= rawSig then
		NetService.notice(player, "Your pets changed. Take a look and try again", "warning")
		PetService.show(player)
		return
	end
	local held = heldNow(save)
	local made: { CrateRules.Pet } = {}
	for _, ids in plan.steps do
		local fused = CrateRules.fuse(save, ids, away)
		if fused == nil then
			break -- never expected: the plan was made from this save a moment ago
		end
		table.insert(made, fused)
	end
	if #made == 0 then
		return
	end
	refillSlots(player, save, held, away)
	-- the pets that came out, each once at its last star, best first
	local last: { [number]: CrateRules.Pet } = {}
	local order: { CrateRules.Pet } = {}
	for _, pet in made do
		if last[pet.id] == nil then
			table.insert(order, pet)
		end
		last[pet.id] = pet
	end
	table.sort(order, function(a: CrateRules.Pet, b: CrateRules.Pet): boolean
		if a.star ~= b.star then
			return a.star > b.star
		end
		return a.id < b.id
	end)
	for index, pet in order do
		if index > MAX_STAR_UPS then
			break
		end
		NetService.fire(player, "PetFused", { id = pet.id, kind = pet.kind, star = pet.star })
	end
	local first = order[1]
	NetService.done(
		player,
		if #order == 1 then `{first.kind} is star {first.star}` else `{#order} pets fused up`
	) -- (quietNotices) the window shows them
	PetService.show(player)
end

function PetService.Init(_services: { [string]: any }) end

function PetService.Start()
	-- (crateTypes, crateKinds) the luck counter's attribute comes and goes with the switches
	for _, flag in { CrateRules.TYPES_FLAG, CrateRules.KINDS_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					PetService.show(player)
				end
			end)
	end
	NetService.on("RequestOpenCrate", { perSecond = 1, burst = 2 }, onOpen)
	NetService.on("RequestPlacePet", { perSecond = 2, burst = 4 }, onPlace)
	NetService.on("RequestEquipBest", { perSecond = 1, burst = 2 }, onEquipBest)
	NetService.on("RequestFusePets", { perSecond = 1, burst = 2 }, onFuse)
	NetService.on("RequestFuseAll", { perSecond = 1, burst = 2 }, onFuseAll)
	DataService.onLoaded:Connect(function(player: Player)
		PetService.show(player)
	end)
	-- the Second pet slot bought, found on join, or the passes switch turned either way: the slots follow
	PassService.changed:Connect(function(player: Player, key: string)
		if key == SECOND_PASS then
			PetService.show(player)
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. Passes.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				PetService.show(player)
			end
		end)
	for _, player in Players:GetPlayers() do
		PetService.show(player)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CrateRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				PetService.show(player)
			end
		end)
end

return PetService
