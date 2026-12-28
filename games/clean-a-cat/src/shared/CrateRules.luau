--!strict
-- CrateRules: crates and pets (issues 511 and 512, switch pets). A crate holds one pet, a cat, rolled on the server from
-- the chance list that shows on the crate before it is opened: every pet with its chance as a percentage, adding up to
-- 100, the same list the roll uses (`odds`), so a shown chance is always the real one. The same list serves earned and
-- bought crates; the day 2 crate ("good") has its own. Crates are earned (the weekly quests, the check in card, now and
-- then a special visitor) and, later, bought with Robux (issue 514, behind PolicyService); coins buy one only at the
-- Travelling Stall (switch stallStock, issue 3576).
-- The player opens a crate with their own tap: no timers, no stock counters, no near miss.
-- A pet stays beside the player (their slot) or beside a worker (that worker's slot) and boosts by its rarity: with a
-- worker, that worker's pay (all their pets together capped at PET_CAP); with the player, their tips. Boosts add, never
-- multiply. A pet already owned is kept; three of the same pet at the same star fuse into one a star higher, for pets
-- only, never Robux, and the result is fixed.
-- The numbers are Design-Agent's in docs/design/clean-a-cat/tuning.md, section 10 (and worker.petCap); change them
-- there and here together. Pure, so tests/specs/CrateRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local CrateRules = {}

CrateRules.FLAG = "pets"
-- "garden" is the Garden Crate (switch crateKinds, issue 1892): a kind every server knows, so a held one is never
-- lost, though nothing gives one while the switch is off.
-- (switch goldCrates, issue 2628) the three gold crates: kinds every server knows, so a held one is never lost.
CrateRules.KINDS = table.freeze({
	"normal",
	"good",
	"gift",
	"star",
	"garden",
	"goldBubble",
	"goldGarden",
	"goldRoyal",
	"snow",
}) :: { string }

-- The "good" crate's name (switch oddsLook, issue 1239; Derek 2026-11-29: "name the crate something better then
-- good crate like maybe cute crate"). Only the words change: the save, the remotes and the odds keep the kind "good".
CrateRules.LOOK_FLAG = "oddsLook"
-- (switch crateKinds, issue 1892) With the Garden and Royal crates in play the good crate is the Royal Crate.
function CrateRules.goodName(isOn: ((flag: string) -> boolean)?): string
	local read = isOn or LiveFlags.isOn
	if read(CrateRules.TYPES_FLAG) and read(CrateRules.KINDS_FLAG) then
		return CrateRules.TYPE_NAMES[CrateRules.ROYAL_KIND]
	end
	return if read(CrateRules.LOOK_FLAG) then "Cute crate" else "Good crate"
end
CrateRules.CRATE_ATTRIBUTE_PREFIX = "Crates_" -- Player attribute Crates_<kind>: crates of that kind held
CrateRules.PET_ATTRIBUTE_PREFIX = "Pet_" -- Player attribute Pet_<slot>: "<kind>:<star>" of the pet in that slot
CrateRules.ODDS_NOTE =
	"Pets you already own are kept. Three of the same can be fused into a star up."

-- The pets by rarity: Model-Agent's CleanACat_Pet_<Name> models (the roster cat body, root attributes Pet, PetId,
-- Rarity and PetScale, a Burst attachment, star pieces as child Models with StarLevel 2 or 3). A rarity's chance is
-- split evenly between its pets.
CrateRules.PETS = table.freeze({
	Common = table.freeze({ "Clover", "Ghost" }),
	Uncommon = table.freeze({ "Ooze", "Glitch" }),
	Rare = table.freeze({ "Angler", "Nebula" }),
	Epic = table.freeze({ "Dragon" }),
	Legendary = table.freeze({ "Blaze" }),
}) :: { [string]: { string } }

-- (issue 883) Model-Agent's eight new crate pets (PR 962) took the old eight's places, rarity for rarity. Saves keep
-- a pet's name as its kind, so a save that still holds an old name gets the new one when it loads
-- (SaveSchema.migrate, through CrateRules.renamed): nobody's pet disappears, and its id, star and slot stay.
CrateRules.RENAMED = table.freeze({
	Cozy = "Clover",
	Scrubby = "Ghost",
	Pebble = "Ooze",
	Pickle = "Glitch",
	Koi = "Angler",
	Bamboo = "Nebula",
	Coral = "Dragon",
	Nimbus = "Blaze",
}) :: { [string]: string }

-- The kind a saved pet goes by now: the new name for an old one, any other kind as it is.
function CrateRules.renamed(kind: string): string
	return CrateRules.RENAMED[kind] or kind
end

-- Pets that come from no crate, with their rarity: the gift stand's pet (GiftRules, issue 521). Never rolled; boosts and
-- shows like any pet of that rarity.
-- The starter pack's golden pet (StarterRules.PET, issue 1090) is one too.
-- The CatPass season pets (CatPassRules.SEASONS, issue 1883) are too: Pompom is season 1's, Snooze season 2's.
-- Jingle, the Winter Bells shop pet (ChristmasRules, issue 2148), is one too: Epic, event only.
CrateRules.GIFT_PETS = table.freeze({
	Starcoat = "Uncommon",
	Midas = "Epic",
	Pompom = "Epic",
	Snooze = "Epic",
	Jingle = "Epic",
}) :: {
	[string]: string,
}

-- (switch crateTypes, issue 1892; Design-Agent's spec features/crate-types.md; Derek, 2026-12-06: "nobody wants to
-- rarely see a legendary or epic when spinning ... you wan't to give them some hope") The first crate type: the
-- normal crate becomes the Bubble Crate, with kinder odds (TYPE_CHANCES) and two more pets, Pearl (Epic) and Halo
-- (Legendary), and a luck counter: the LUCK_COUNT-th crate of a type in a row with no Epic or better gives one
-- (LUCK_EPIC and LUCK_LEGENDARY), said on its chance list. The Garden and Royal crates follow when their pets exist.
-- The switch is read here (typesOn), so the list shown and the roll always agree. Every other crate keeps its list.
CrateRules.TYPES_FLAG = "crateTypes"
--
-- (switch crateKinds, issue 1892, the second part; needs crateTypes) The other two crates, each with its own pets
-- and its own kind of bonus in place of tips (POWERS):
--   * the Garden Crate, kind "garden": ten pets that make washes quicker, the Bubble Crate's chances;
--   * the Royal Crate, which is the good crate (ROYAL_KIND) under its new name: eight pets that bring rarer cats,
--     no Commons, 40, 35, 18 and 7. With the switch off the good crate is as it always was.
-- Both have the luck counter. Model-Agent's garden fish is saved as "Finn": "Koi" is an old pet's name that every
-- load turns into "Angler" (RENAMED), so a pet saved under it would change the next time its owner joined.
CrateRules.KINDS_FLAG = "crateKinds"
CrateRules.GARDEN_KIND = "garden"
CrateRules.ROYAL_KIND = "good"
local typePets: any = {
	normal = table.freeze({
		Common = table.freeze({ "Clover", "Ghost" }),
		Uncommon = table.freeze({ "Ooze", "Glitch" }),
		Rare = table.freeze({ "Angler", "Nebula" }),
		Epic = table.freeze({ "Dragon", "Pearl" }),
		Legendary = table.freeze({ "Blaze", "Halo" }),
	}),
	garden = table.freeze({
		Common = table.freeze({ "Sprout", "Twig" }),
		Uncommon = table.freeze({ "Petal", "Bumble" }),
		Rare = table.freeze({ "Fern", "Finn" }),
		Epic = table.freeze({ "Thorn", "Lotus" }),
		Legendary = table.freeze({ "Bloom", "Solstice" }),
	}),
	good = table.freeze({
		Common = table.freeze({}),
		Uncommon = table.freeze({ "Page", "Duchess" }),
		Rare = table.freeze({ "Knight", "Jester" }),
		Epic = table.freeze({ "Prince", "Princess" }),
		Legendary = table.freeze({ "King", "Queen" }),
	}),
}
-- (switch snowCrate, issue 2673; spec features/snow-crate.md) the Snow Crate's eight winter pets. The names are
-- the spec's and may change with Model-Agent's models (issue 2672); until those land a pet shows no model.
typePets.snow = table.freeze({
	Common = table.freeze({ "Flurry", "Mitten" }),
	Uncommon = table.freeze({ "Pom", "Tassel" }),
	Rare = table.freeze({ "Frost", "Sleet" }),
	Epic = table.freeze({ "Icicle" }),
	Legendary = table.freeze({ "Snowball" }),
})
-- (switch cosmeticCrates, issue 4743; design features/cosmetic-crate.md) The nine Winter Bells pets move into the Bubble
-- Crate, so it and its gold crate hold these. A rarity keeps its chance and splits it between more pets: Common 10.5%
-- each, Uncommon 7%, Rare 4.5%, Epic 2.25%, Legendary 1%. A Snow Crate still held keeps its own list.
CrateRules.MIXED_FLAG = "cosmeticCrates"
local mixedPets = table.freeze({
	Common = table.freeze({ "Clover", "Ghost", "Flurry", "Mitten" }),
	Uncommon = table.freeze({ "Ooze", "Glitch", "Pom", "Tassel" }),
	Rare = table.freeze({ "Angler", "Nebula", "Frost", "Sleet" }),
	Epic = table.freeze({ "Dragon", "Pearl", "Icicle", "Jingle" }),
	Legendary = table.freeze({ "Blaze", "Halo", "Snowball" }),
})
CrateRules.MIXED_PETS = table.freeze({
	normal = mixedPets,
	goldBubble = mixedPets,
}) :: { [string]: { [string]: { string } } }
-- (goldCrates) each gold crate holds its plain crate's pets (only its Epic and Legendary ones can come out)
typePets.goldBubble = typePets.normal
typePets.goldGarden = typePets.garden
typePets.goldRoyal = typePets.good
CrateRules.TYPE_PETS = table.freeze(typePets) :: { [string]: { [string]: { string } } }
-- (switch goldCrates, issue 2628; Derek 2026-12-09: "make more variety of crates"; Catch a Cat Cafe's golden crates)
-- A gold version of each crate type: the very same pets as its plain crate, Epic or better only, at the luck
-- counter's odds (LUCK_EPIC, LUCK_LEGENDARY). Earned only, never sold (AchievementRules.reward), its chance list shown
-- before every open as every crate's is. No luck counter: every one is Epic or better already.
CrateRules.GOLD_FLAG = "goldCrates"
CrateRules.GOLD_OF = table.freeze({
	goldBubble = "normal",
	goldGarden = "garden",
	goldRoyal = "good",
}) :: { [string]: string }
local GOLD_CHANCES = table.freeze({
	Common = 0,
	Uncommon = 0,
	Rare = 0,
	Epic = 75, -- as LUCK_EPIC
	Legendary = 25, -- as LUCK_LEGENDARY
})
CrateRules.TYPE_CHANCES = table.freeze({
	normal = table.freeze({ Common = 42, Uncommon = 28, Rare = 18, Epic = 9, Legendary = 3 }),
	garden = table.freeze({ Common = 42, Uncommon = 28, Rare = 18, Epic = 9, Legendary = 3 }),
	good = table.freeze({ Common = 0, Uncommon = 40, Rare = 35, Epic = 18, Legendary = 7 }),
	goldBubble = GOLD_CHANCES,
	goldGarden = GOLD_CHANCES,
	goldRoyal = GOLD_CHANCES,
	-- (snowCrate) the Bubble and Garden Crates' chances: Flurry and Mitten 21% each, Pom and Tassel 14%, Frost and
	-- Sleet 9%, Icicle 9%, Snowball 3%
	snow = table.freeze({ Common = 42, Uncommon = 28, Rare = 18, Epic = 9, Legendary = 3 }),
}) :: { [string]: { [string]: number } }
CrateRules.TYPE_NAMES = table.freeze({
	normal = "Bubble Crate",
	garden = "Garden Crate",
	good = "Royal Crate",
	goldBubble = "Gold Bubble Crate",
	goldGarden = "Gold Garden Crate",
	goldRoyal = "Gold Royal Crate",
	snow = "Snow Crate",
}) :: { [string]: string }

-- Whether `kind` is a gold crate.
function CrateRules.isGold(kind: string): boolean
	return CrateRules.GOLD_OF[kind] ~= nil
end
-- The pets only a crate type has, with their rarity: known to every server, so a pet won while the switch was on
-- keeps its rarity and boost when it goes off.
CrateRules.TYPE_ONLY_PETS = table.freeze({
	Pearl = "Epic",
	Halo = "Legendary",
	Sprout = "Common",
	Twig = "Common",
	Petal = "Uncommon",
	Bumble = "Uncommon",
	Fern = "Rare",
	Finn = "Rare",
	Thorn = "Epic",
	Lotus = "Epic",
	Bloom = "Legendary",
	Solstice = "Legendary",
	Page = "Uncommon",
	Duchess = "Uncommon",
	Knight = "Rare",
	Jester = "Rare",
	Prince = "Epic",
	Princess = "Epic",
	King = "Legendary",
	Queen = "Legendary",
	-- (snowCrate) the Snow Crate's pets
	Flurry = "Common",
	Mitten = "Common",
	Pom = "Uncommon",
	Tassel = "Uncommon",
	Frost = "Rare",
	Sleet = "Rare",
	Icicle = "Epic",
	Snowball = "Legendary",
}) :: { [string]: string }
-- (crateKinds) What a Garden or Royal pet does in place of tips: "speed" (hand washes beside the player, that
-- helper's washes beside a helper) or "luck" (rarer cats visit, wherever it sits). A pet not listed gives tips.
-- The numbers are PerkRules.POWER.
CrateRules.POWERS = table.freeze({
	Sprout = "speed",
	Twig = "speed",
	Petal = "speed",
	Bumble = "speed",
	Fern = "speed",
	Finn = "speed",
	Thorn = "speed",
	Lotus = "speed",
	Bloom = "speed",
	Solstice = "speed",
	Page = "luck",
	Duchess = "luck",
	Knight = "luck",
	Jester = "luck",
	Prince = "luck",
	Princess = "luck",
	King = "luck",
	Queen = "luck",
}) :: { [string]: string }
-- (switch snowCrate, issue 2673; spec features/snow-crate.md) The Snow Crate, kind "snow": earned only during a
-- winter event (500 bells at the Event Booth, at most SNOW_MAX an event), never sold.
-- A kind every server knows, so a held one is never lost; nothing gives one while the switch is off.
-- Its pets' bonus is Bells: while a winter event runs (bellsOn) each one adds BELLS[rarity] to the bells of every
-- task (ChristmasRules.EARN), from any slot, stars multiplying, all together at most BELLS_CAP (PerkRules.bells);
-- the daily cap and the booth gift do not change. Any other time it gives the tips of its rarity, like a Bubble pet.
CrateRules.SNOW_FLAG = "snowCrate"
CrateRules.SNOW_KIND = "snow"
CrateRules.BELLS = table.freeze({
	Common = 0.1,
	Uncommon = 0.12,
	Rare = 0.15,
	Epic = 0.2,
	Legendary = 0.25,
}) :: { [string]: number }
CrateRules.BELLS_CAP = 0.4

-- Whether `kind` is a Snow pet (a Bells pet).
function CrateRules.isBellsPet(kind: string): boolean
	local rarity = CrateRules.TYPE_ONLY_PETS[kind]
	return rarity ~= nil and table.find(CrateRules.TYPE_PETS.snow[rarity] or {}, kind) ~= nil
end

-- Whether a Snow pet gives bells now: `on` when given (a test), else the switch snowCrate on and a winter event
-- running on the event clock (ChristmasRules.running). Off, a Snow pet gives tips.
function CrateRules.bellsOn(on: boolean?): boolean
	if on ~= nil then
		return on
	end
	return LiveFlags.isOn(CrateRules.SNOW_FLAG)
		and ChristmasRules.running(LiveFlags.isOn(ChristmasRules.FLAG), ChristmasRules.now())
end

CrateRules.LUCK_COUNT = 10
CrateRules.LUCK_EPIC = 75
CrateRules.LUCK_LEGENDARY = 25
CrateRules.LUCK_ATTRIBUTE_PREFIX = "CrateLuck_" -- Player attribute CrateLuck_<kind>: crates until the sure Epic, 1 to 10

-- Whether crate types are in play: `on` when given (a test), the switch otherwise.
function CrateRules.typesOn(on: boolean?): boolean
	if on ~= nil then
		return on
	end
	return LiveFlags.isOn(CrateRules.TYPES_FLAG)
end

-- Whether the Garden and Royal crates are in play: crate types on, and `kinds` when given (a test), the switch
-- crateKinds otherwise.
function CrateRules.kindsOn(kinds: boolean?, types: boolean?): boolean
	if not CrateRules.typesOn(types) then
		return false
	end
	if kinds ~= nil then
		return kinds
	end
	return LiveFlags.isOn(CrateRules.KINDS_FLAG)
end

-- The pets by rarity in crate `kind` now, the one table the chance list and the roll both read. `mixed` is for tests
-- (the switch cosmeticCrates when nil).
function CrateRules.petsOf(
	kind: string,
	types: boolean?,
	kinds: boolean?,
	mixed: boolean?
): { [string]: { string } }
	if not CrateRules.typed(kind, types, kinds) then
		return CrateRules.PETS
	end
	local more = CrateRules.MIXED_PETS[kind]
	if more then
		if mixed == nil then
			mixed = LiveFlags.isOn(CrateRules.MIXED_FLAG)
		end
		if mixed then
			return more
		end
	end
	return CrateRules.TYPE_PETS[kind]
end

-- Whether crate `kind` uses its type's pets and chances now: the Bubble Crate with crateTypes, the Royal Crate
-- with crateKinds too, and the Garden Crate always (it was never anything else).
function CrateRules.typed(kind: string, types: boolean?, kinds: boolean?): boolean
	if CrateRules.TYPE_CHANCES[kind] == nil then
		return false
	end
	if
		kind == CrateRules.GARDEN_KIND
		or kind == CrateRules.SNOW_KIND
		or CrateRules.isGold(kind)
	then
		return true -- (goldCrates, snowCrate) a gold or Snow crate, like the Garden Crate, was never anything else
	end
	if kind == CrateRules.ROYAL_KIND then
		return CrateRules.kindsOn(kinds, types)
	end
	return CrateRules.typesOn(types)
end

-- Crate `kind`'s name as the game says it now.
function CrateRules.nameOf(kind: string, types: boolean?, kinds: boolean?): string
	if kind == CrateRules.ROYAL_KIND and not CrateRules.typed(kind, types, kinds) then
		return CrateRules.goodName()
	end
	if CrateRules.typed(kind, types, kinds) then
		return CrateRules.TYPE_NAMES[kind]
	end
	return "Crate"
end

-- Whether crate `kind` has a luck counter now.
function CrateRules.hasLuck(kind: string, on: boolean?, kinds: boolean?): boolean
	if CrateRules.isGold(kind) then
		return false -- (goldCrates) every gold crate is Epic or better already
	end
	return CrateRules.typesOn(on) and CrateRules.typed(kind, on, kinds)
end

-- Crates of `kind` until the sure Epic or better, from the save's count of crates opened since the last one (1 to
-- LUCK_COUNT).
function CrateRules.luckLeft(count: number?): number
	local opened = math.clamp(math.floor(count or 0), 0, CrateRules.LUCK_COUNT - 1)
	return CrateRules.LUCK_COUNT - opened
end

-- The line the chance list adds for a crate with a luck counter, so the chances shown stay true.
function CrateRules.luckLine(kind: string, on: boolean?, kinds: boolean?): string?
	if not CrateRules.hasLuck(kind, on, kinds) then
		return nil
	end
	return `Every {CrateRules.LUCK_COUNT}th crate in a row with no Epic or better gives an Epic ({CrateRules.LUCK_EPIC}%) or a Legendary ({CrateRules.LUCK_LEGENDARY}%).`
end

-- Percent per rarity for each crate kind; each sums to 100 (tuning crate.chance and crate.good).
CrateRules.CHANCES = table.freeze({
	normal = table.freeze({ Common = 50, Uncommon = 26, Rare = 16, Epic = 6, Legendary = 2 }),
	good = table.freeze({ Common = 30, Uncommon = 30, Rare = 24, Epic = 12, Legendary = 4 }),
	-- (crateKinds) the Garden Crate is always its type (CrateRules.typed), so this row only makes it a kind
	garden = table.freeze({ Common = 42, Uncommon = 28, Rare = 18, Epic = 9, Legendary = 3 }),
	gift = table.freeze({ Common = 0, Uncommon = 69, Rare = 24, Epic = 6, Legendary = 1 }),
	-- (switch checkinPlus, issue 1286) the check in card's day 7 crate: earned only, never sold, its list shown as
	-- every crate's is
	star = table.freeze({ Common = 0, Uncommon = 0, Rare = 70, Epic = 25, Legendary = 5 }),
	-- (goldCrates) the gold crates are always their type (CrateRules.typed), so these rows only make them kinds
	goldBubble = table.freeze({ Common = 0, Uncommon = 0, Rare = 0, Epic = 75, Legendary = 25 }),
	goldGarden = table.freeze({ Common = 0, Uncommon = 0, Rare = 0, Epic = 75, Legendary = 25 }),
	goldRoyal = table.freeze({ Common = 0, Uncommon = 0, Rare = 0, Epic = 75, Legendary = 25 }),
	-- (snowCrate) the Snow Crate is always its type (CrateRules.typed), so this row only makes it a kind
	snow = table.freeze({ Common = 42, Uncommon = 28, Rare = 18, Epic = 9, Legendary = 3 }),
}) :: { [string]: { [string]: number } }

-- (switch giftCrate, issue 859) Derek, 2026-11-26: "for the group reward maybe make it a crate to open so that people
-- can pull something from it". The gift crate, given once for the favourite and the group (GiftService), has its own
-- chance per pet (Design-Agent's spec; its rarities' sums are CHANCES.gift): no Commons, so it is never worse than
-- Starcoat was, and Starcoat comes only from it. A crate kind listed here uses these percents instead of an even split.
CrateRules.GIFT_FLAG = "giftCrate"
CrateRules.GIFT_KIND = "gift"

-- (switch cratePics, issue 1937; Derek on dev, 2026-12-06: "make the crates have different pictures depending on what
-- crate and look better the rarer they are") Each crate type's own picture (Model-Agent's, UI/HUD/Icons): the Gift
-- and Star crates always, and the Bubble, Garden and Royal crates while the crate goes by that name (CrateRules.typed),
-- so a picture never says Royal over a crate the words call something else. Off, or for a kind with no picture, it is
-- the plain crate. `isOn` reads the switches (LiveFlags when nil).
CrateRules.PICS_FLAG = "cratePics"
CrateRules.PLAIN_ICON = "Crate"
local PICS = table.freeze({
	normal = "CrateBubble",
	good = "CrateRoyal",
	garden = "CrateGarden",
	gift = "CrateGift",
	star = "CrateStar",
	-- (goldCrates) the plain crate's picture until the gold pictures are uploaded; the name and the gold card say gold
	goldBubble = "CrateBubble",
	goldGarden = "CrateGarden",
	goldRoyal = "CrateRoyal",
	snow = "CrateSnow", -- (snowCrate) Model-Agent's snowy crate (issue 2672)
}) :: { [string]: string }

function CrateRules.icon(kind: string?, isOn: ((flag: string) -> boolean)?): string
	local read = isOn or LiveFlags.isOn
	if kind == nil or not read(CrateRules.PICS_FLAG) then
		return CrateRules.PLAIN_ICON
	end
	if kind == CrateRules.GIFT_KIND or kind == "star" then
		return PICS[kind]
	end
	if CrateRules.typed(kind, read(CrateRules.TYPES_FLAG), read(CrateRules.KINDS_FLAG)) then
		return PICS[kind] or CrateRules.PLAIN_ICON
	end
	return CrateRules.PLAIN_ICON
end

-- (switch crateNow, issue 4617; Derek 2026-12-25: "the image is kind of an old image of the bubbles crate") The
-- picture `name` as it is drawn now: the plain crate is the Bubble Crate while it goes by that name.
CrateRules.NOW_FLAG = "crateNow"
function CrateRules.drawn(name: string, isOn: ((flag: string) -> boolean)?): string
	if name ~= CrateRules.PLAIN_ICON or not (isOn or LiveFlags.isOn)(CrateRules.NOW_FLAG) then
		return name
	end
	return CrateRules.icon("normal", isOn)
end

CrateRules.PET_CHANCES = table.freeze({
	gift = table.freeze({
		Starcoat = 23,
		Ooze = 23,
		Glitch = 23,
		Angler = 12,
		Nebula = 12,
		Dragon = 6,
		Blaze = 1,
	}),
}) :: { [string]: { [string]: number } }

-- Boost per rarity (tuning pet.boost), and times it at each star (pet.starUp).
CrateRules.BOOST =
	table.freeze({ Common = 0.05, Uncommon = 0.08, Rare = 0.12, Epic = 0.16, Legendary = 0.2 }) :: {
		[string]: number,
	}
CrateRules.STAR_TIMES = table.freeze({ 1, 1.5, 2 }) :: { number }
CrateRules.MAX_STAR = 3
CrateRules.FUSE_COUNT = 3
CrateRules.PET_CAP = 0.3 -- worker.petCap: a worker's pets together boost their pay at most this much
-- (switch bigSteps, issue 1594; tuning section 17. Derek, 2026-12-03: "everything should at least be 10% ...
-- increase pets also if needed") With the switch on a pet's tips are BIG_BOOST and a helper's pets may add
-- BIG_PET_CAP. The switch is read here, in boostFor and petCap, so every screen and every payment get the same
-- number with no caller to forget; a flip brings the old numbers back.
CrateRules.BIG_FLAG = "bigSteps"
CrateRules.BIG_BOOST =
	table.freeze({ Common = 0.1, Uncommon = 0.15, Rare = 0.2, Epic = 0.3, Legendary = 0.4 }) :: {
		[string]: number,
	}
CrateRules.BIG_PET_CAP = 0.5

-- (switch rarityLadder, issue 3761; Derek 2026-12-21: "make legendary pets much better my king pet sucks ... can give
-- it lots of stats and op stats almost always better rarities should have better stats then previous") With the
-- switch on every pet, Garden and Royal pets too, gives the tips of its rarity (LADDER_BOOST, a big step up to
-- Legendary) on top of its power, and a helper's pets may add LADDER_PET_CAP. The perks' floors are PerkRules.LADDER_*.
-- Read here, in boostFor, boost and petCap, so every screen and payment agree; `ladder` is for tests.
CrateRules.LADDER_FLAG = "rarityLadder"
CrateRules.LADDER_BOOST =
	table.freeze({ Common = 0.1, Uncommon = 0.15, Rare = 0.2, Epic = 0.3, Legendary = 0.6 }) :: {
		[string]: number,
	}
CrateRules.LADDER_PET_CAP = 1

-- Whether the rarity ladder is in play: `on` when given (a test), the switch otherwise.
function CrateRules.ladderOn(on: boolean?): boolean
	if on ~= nil then
		return on
	end
	return LiveFlags.isOn(CrateRules.LADDER_FLAG)
end

-- Whether the bigger numbers are in play: `big` when given (a test), the switch otherwise.
function CrateRules.bigOn(big: boolean?): boolean
	if big ~= nil then
		return big
	end
	return LiveFlags.isOn(CrateRules.BIG_FLAG)
end

-- A one star pet's tips by rarity, as the switch makes them.
function CrateRules.boostFor(rarity: string, big: boolean?, ladder: boolean?): number
	if CrateRules.ladderOn(ladder) then
		return CrateRules.LADDER_BOOST[rarity] or 0
	end
	local boosts = if CrateRules.bigOn(big) then CrateRules.BIG_BOOST else CrateRules.BOOST
	return boosts[rarity] or 0
end

-- The most a helper's pets together add to their pay, as the switch makes it.
function CrateRules.petCap(big: boolean?, ladder: boolean?): number
	if CrateRules.ladderOn(ladder) then
		return CrateRules.LADDER_PET_CAP
	end
	return if CrateRules.bigOn(big) then CrateRules.BIG_PET_CAP else CrateRules.PET_CAP
end
CrateRules.PLAYER_SLOT = "player"

-- The Robux crate (issue 514, switch crateShop; tuning crate.price): a developer product per row, each giving that many
-- normal crates, the very crate that is earned, with the same chance list. A paid random item: the chances show before
-- any buy, and a player whose PolicyService info restricts paid random items never sees it (the Player attribute
-- SHOP_ATTRIBUTE stays nil for them) and keeps the earned crates.
CrateRules.SHOP_FLAG = "crateShop"
CrateRules.SHOP_KIND = "normal"
CrateRules.SHOP_ATTRIBUTE = "CrateShop" -- Player attribute: true while this player may buy crates for Robux
CrateRules.SHOP = table.freeze({ CrateOne = 1, CrateFive = 5 }) :: { [string]: number } -- Products key -> crates
CrateRules.SHOP_KEYS = table.freeze({ "CrateOne", "CrateFive" }) :: { string } -- the shop's order

export type Odds = { pet: string, rarity: string, percent: number, boost: number }
export type Pet = { id: number, kind: string, star: number, slot: string? }

local PET_RARITY: { [string]: string } = {}
for _, rarity in CatRules.RARITIES do
	local pets: { string } = CrateRules.PETS[rarity] or {}
	for _, pet in pets do
		PET_RARITY[pet] = rarity
	end
end
for pet, rarity in CrateRules.GIFT_PETS do
	PET_RARITY[pet] = rarity
end
for pet, rarity in CrateRules.TYPE_ONLY_PETS do
	PET_RARITY[pet] = rarity
end

function CrateRules.rarityOf(pet: string): string?
	return PET_RARITY[pet]
end

function CrateRules.cleanKind(raw: unknown): string?
	if type(raw) ~= "string" or CrateRules.CHANCES[raw] == nil then
		return nil
	end
	return raw
end

-- The chance list of crate `kind`: every pet with its percent and its boost at star 1, rarest last. The roll uses this
-- very list. `ladder` and `mixed` are for tests.
function CrateRules.odds(
	kind: string,
	types: boolean?,
	kinds: boolean?,
	ladder: boolean?,
	mixed: boolean?
): { Odds }
	local clean = CrateRules.cleanKind(kind) or "normal"
	local typed = CrateRules.typed(clean, types, kinds)
	local chances = if typed then CrateRules.TYPE_CHANCES[clean] else CrateRules.CHANCES[clean]
	local petsOf = CrateRules.petsOf(clean, types, kinds, mixed)
	local out: { Odds } = {}
	local perPet = CrateRules.PET_CHANCES[clean]
	if perPet then
		-- its own percent per pet, rarest last, the gift pets with their rarity
		for _, rarity in CatRules.RARITIES do
			local names: { string } = {}
			for pet, percent in perPet do
				if PET_RARITY[pet] == rarity and percent > 0 then
					table.insert(names, pet)
				end
			end
			table.sort(names, function(a: string, b: string): boolean
				if perPet[a] ~= perPet[b] then
					return perPet[a] > perPet[b]
				end
				return a < b
			end)
			for _, pet in names do
				table.insert(out, {
					pet = pet,
					rarity = rarity,
					percent = perPet[pet],
					boost = CrateRules.boostFor(rarity),
				})
			end
		end
		return out
	end
	local gold = CrateRules.isGold(clean)
	for _, rarity in CatRules.RARITIES do
		local pets: { string } = petsOf[rarity] or {}
		if gold and (chances[rarity] or 0) <= 0 then
			continue -- (goldCrates) only the pets it can give: its Epic and Legendary ones
		end
		for _, pet in pets do
			table.insert(out, {
				pet = pet,
				rarity = rarity,
				percent = chances[rarity] / #pets,
				-- (crateKinds) a Garden or Royal pet gives no tips: its line is PerkRules'. (rarityLadder) every pet
				-- gives its rarity's tips, so the chance list never reads "+0% tips"
				boost = if CrateRules.POWERS[pet] and not CrateRules.ladderOn(ladder)
					then 0
					else CrateRules.boostFor(rarity, nil, ladder),
			})
		end
	end
	return out
end

-- A pet from crate `kind`. `random()` returns a number in [0, 1). `sure`: the luck counter's crate, an Epic or
-- better, LUCK_EPIC to LUCK_LEGENDARY, each rarity's pets even.
function CrateRules.roll(
	kind: string,
	random: () -> number,
	sure: boolean?,
	types: boolean?,
	kinds: boolean?,
	mixed: boolean?
): string
	if sure then
		local clean = CrateRules.cleanKind(kind) or "normal"
		local pets = CrateRules.petsOf(clean, types, kinds, mixed)
		local legendary = random() * 100 >= CrateRules.LUCK_EPIC
		local names = pets[if legendary then "Legendary" else "Epic"]
		return names[math.clamp(math.floor(random() * #names) + 1, 1, #names)]
	end
	local list = CrateRules.odds(kind, types, kinds, nil, mixed)
	local pick = random() * 100
	local total = 0
	for _, entry in list do
		total += entry.percent
		if pick < total then
			return entry.pet
		end
	end
	return list[#list].pet
end

-- How much one pet boosts, as a share (0.05 is +5%). `bells` (tests; CrateRules.bellsOn when nil): whether a winter
-- event runs, when a Snow pet gives bells in place of tips.
function CrateRules.boost(
	kind: string,
	star: number,
	big: boolean?,
	bells: boolean?,
	ladder: boolean?
): number
	if CrateRules.POWERS[kind] and not CrateRules.ladderOn(ladder) then
		return 0 -- (crateKinds) a Garden or Royal pet's bonus is its power, not tips; (rarityLadder) both
	end
	if CrateRules.isBellsPet(kind) and CrateRules.bellsOn(bells) then
		return 0 -- (snowCrate) during a winter event a Snow pet's bonus is bells (PerkRules.bells), not tips
	end
	local rarity = CrateRules.rarityOf(kind)
	local times = CrateRules.STAR_TIMES[math.clamp(math.floor(star), 1, CrateRules.MAX_STAR)] or 1
	return if rarity then CrateRules.boostFor(rarity, big, ladder) * times else 0
end

-- The boosts of every pet in `slots` added together, at most `cap` when given.
function CrateRules.boostOf(pets: { Pet }, slots: { string }, cap: number?): number
	local total = 0
	for _, pet in pets do
		if pet.slot ~= nil and table.find(slots, pet.slot) then
			total += CrateRules.boost(pet.kind, pet.star)
		end
	end
	return if cap then math.min(total, cap) else total
end

-- The player's own slots: "player", and "player2" with the Second pet slot pass (`second`, issue 518).
function CrateRules.playerSlots(second: boolean?): { string }
	return if second
		then { CrateRules.PLAYER_SLOT, CrateRules.PLAYER_SLOT .. "2" }
		else { CrateRules.PLAYER_SLOT }
end

-- Worker `id`'s slots: "<id>1", and "<id>2" with the Second pet slot pass.
function CrateRules.workerSlots(id: string, second: boolean?): { string }
	return if second then { `{id}1`, `{id}2` } else { `{id}1` }
end

-- The slots a save has: the player's, and one beside each hired worker ("<id>1"); with `second` (the Second pet slot
-- pass, tuning pet.slots) two each. A pet left in a second slot once the pass no longer counts boosts nothing.
function CrateRules.slots(save: { workers: { [string]: any } }, second: boolean?): { string }
	local out = CrateRules.playerSlots(second)
	for id in save.workers do
		for _, slot in CrateRules.workerSlots(id, second) do
			table.insert(out, slot)
		end
	end
	table.sort(out)
	return out
end

type Save = {
	crates: { [string]: number },
	pets: { Pet },
	nextPetId: number,
	workers: { [string]: any },
	crateLuck: { [string]: number }?,
}

local function find(save: Save, id: number): (Pet?, number?)
	for index, pet in save.pets do
		if pet.id == id then
			return pet, index
		end
	end
	return nil, nil
end

-- (issue 4369) How many of the unopened SHOP_KIND crates in `save` were bought with Robux: the save's boughtCrates, at
-- most what is held. An open does not count it down, so earned crates count as opened first.
function CrateRules.boughtHeld(save: {
	crates: { [string]: number },
	boughtCrates: number?,
}): number
	local bought: unknown = save.boughtCrates
	if type(bought) ~= "number" or bought ~= bought then
		return 0
	end
	return math.clamp(math.floor(bought), 0, math.max(0, save.crates[CrateRules.SHOP_KIND] or 0))
end

-- Adds `count` crates bought with Robux to `save`.
function CrateRules.addBought(
	save: { crates: { [string]: number }, boughtCrates: number? },
	count: number
)
	local kind = CrateRules.SHOP_KIND
	save.boughtCrates = CrateRules.boughtHeld(save) + count
	save.crates[kind] = (save.crates[kind] or 0) + count
end

-- Opens one crate of `kind` from `save`: the pet goes into the save (into the player's slot when it is empty). Nil when
-- the save holds no such crate.
-- (crateTypes) A crate with a luck counter counts in save.crateLuck the crates opened since its last Epic or better.
function CrateRules.open(
	save: Save,
	kind: string,
	random: () -> number,
	types: boolean?,
	kinds: boolean?
): Pet?
	local clean = CrateRules.cleanKind(kind)
	if clean == nil or (save.crates[clean] or 0) < 1 then
		return nil
	end
	save.crates[clean] -= 1
	local luck = CrateRules.hasLuck(clean, types, kinds)
	local count = 0
	if luck then
		local held = save.crateLuck
		count = if held then CrateRules.LUCK_COUNT - CrateRules.luckLeft(held[clean]) else 0
	end
	local sure = luck and count >= CrateRules.LUCK_COUNT - 1
	local kindRolled = CrateRules.roll(clean, random, sure, types, kinds)
	if luck then
		local rarity = PET_RARITY[kindRolled]
		local held: { [string]: number } = save.crateLuck or {}
		held[clean] = if rarity == "Epic" or rarity == "Legendary" then 0 else count + 1
		save.crateLuck = held
	end
	local pet: Pet = { id = save.nextPetId, kind = kindRolled, star = 1, slot = nil }
	save.nextPetId += 1
	local playerSlotTaken = false
	for _, other in save.pets do
		if other.slot == CrateRules.PLAYER_SLOT then
			playerSlotTaken = true
		end
	end
	if not playerSlotTaken then
		pet.slot = CrateRules.PLAYER_SLOT
	end
	table.insert(save.pets, pet)
	return pet
end

-- Puts pet `id` in `slot` (nil sends it to the pen). A pet already there goes to the pen. False when the pet or the
-- slot is not the save's (`second`: the Second pet slot pass counts). `away` (switch hotelPets, HotelRules.away): the
-- ids of the pets asleep in the Cat Hotel, which take no slot until they check out.
function CrateRules.place(
	save: Save,
	id: number,
	slot: string?,
	second: boolean?,
	away: { [number]: boolean }?
): boolean
	local pet = find(save, id)
	if pet == nil or (slot ~= nil and table.find(CrateRules.slots(save, second), slot) == nil) then
		return false
	end
	if slot ~= nil and away and away[id] then
		return false
	end
	if slot ~= nil then
		for _, other in save.pets do
			if other.slot == slot then
				other.slot = nil
			end
		end
	end
	pet.slot = slot
	return true
end

-- Fuses the three pets `ids` (the same pet at the same star, below the top, all different and all the save's) into
-- the first of them a star higher; the other two are gone. Returns the fused pet, or nil and nothing changes.
-- `away` (switch hotelPets, HotelRules.away): a pet asleep in the Cat Hotel is never fused, so a stay always has
-- its pet to give back.
function CrateRules.fuse(save: Save, ids: { number }, away: { [number]: boolean }?): Pet?
	if #ids ~= CrateRules.FUSE_COUNT then
		return nil
	end
	local pets: { Pet } = {}
	for index, id in ids do
		if table.find(ids, id) ~= index then
			return nil -- the same pet twice
		end
		if away and away[id] then
			return nil
		end
		local pet = find(save, id)
		if pet == nil then
			return nil
		end
		table.insert(pets, pet)
	end
	local first = pets[1]
	for _, pet in pets do
		if pet.kind ~= first.kind or pet.star ~= first.star then
			return nil
		end
	end
	if first.star >= CrateRules.MAX_STAR then
		return nil
	end
	for index = 2, #pets do
		local _, at = find(save, pets[index].id)
		if at then
			table.remove(save.pets, at)
		end
	end
	first.star += 1
	return first
end

return table.freeze(CrateRules)
