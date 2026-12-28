--!strict
-- PerkRules: what a pet does beyond tip money (switch petPerks, issues 1503 and 1504). Derek, 2026-12-02: "make it so
-- pets do more then just + money amount can do + rare customer % ... and can have mixed things like +5% tip money and
-- +10% rare customer chance etc".
--
-- Every pet keeps its tip money (CrateRules.boost, unchanged, so nobody's pet ever gives less than before); the rarer
-- pets add one or two of four more perks, each an effect the Build catalogue already has:
--   rarer        a share of each customer roll moved one rarity up (the Spa Sign's effect, CatRules.shifted)
--   patience     heart bars last this much longer
--   speed        hand wash steps go this much faster (the scrub, the lather and the rinse)
--   helperSpeed  the player's helpers wash this much faster
-- A star multiplies every line as it does the tips (CrateRules.STAR_TIMES). Only pets beside the PLAYER count for
-- these; beside a helper a pet still raises that helper's pay as before. Perks add, never multiply, and each kind has
-- a cap that pets and the Cat Index's permanent bonuses (issue 1505) share; the builds' own caps are separate.
-- No save change: a perk comes from the pet's kind and star.
-- The numbers are Design-Agent's (issue 1503; tuning section 10, rows pet.perks, pet.perkKinds, perk.caps); change
-- them there and here together. Pure, so tests/specs/PerkRules.spec.luau covers it.
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local PerkRules = {}

PerkRules.FLAG = "petPerks"

export type Perks = {
	tips: number,
	rarer: number,
	patience: number,
	speed: number,
	helperSpeed: number,
}

-- The perks beyond tips, in the order their lines are written.
PerkRules.EXTRA = table.freeze({ "rarer", "patience", "speed", "helperSpeed" }) :: { string }

-- The words after the percent, one perk a line: "+5% tips", "+3% rare cats".
PerkRules.SAY = table.freeze({
	tips = "tips",
	rarer = "rare cats",
	patience = "patience",
	speed = "faster wash",
	helperSpeed = "faster helpers",
	bells = "bells", -- (snowCrate) a Snow pet during a winter event
}) :: { [string]: string }

-- Each pet's perks beyond its tips, at one star (issue 1503's roster).
PerkRules.PETS = table.freeze({
	Clover = table.freeze({}),
	Ghost = table.freeze({ patience = 0.05 }),
	Ooze = table.freeze({ speed = 0.05 }),
	Glitch = table.freeze({ rarer = 0.03 }),
	Starcoat = table.freeze({ patience = 0.05 }),
	Angler = table.freeze({ rarer = 0.05 }),
	Nebula = table.freeze({ patience = 0.1 }),
	Dragon = table.freeze({ rarer = 0.05, helperSpeed = 0.05 }),
	Midas = table.freeze({ rarer = 0.05 }),
	Pompom = table.freeze({ speed = 0.05 }), -- the CatPass season 1 pet (issue 1883)
	Snooze = table.freeze({ patience = 0.05 }), -- the season 2 one (issue 4769)
	Jingle = table.freeze({}), -- the Winter Bells shop pet (issue 2148): an Epic's tips only, no extra perk
	Blaze = table.freeze({ rarer = 0.1, helperSpeed = 0.1 }),
}) :: { [string]: { [string]: number } }

-- The most each kind gives from pets and Cat Index bonuses together (Design on issue 1503, 2026-12-02). Tips keep
-- their own rules.
PerkRules.CAPS = table.freeze({
	rarer = 0.2,
	patience = 0.25,
	speed = 0.2,
	helperSpeed = 0.2,
}) :: { [string]: number }

-- (switch bigSteps, issue 1594; tuning section 17, rows pet.perks and perk.caps) With the switch on every extra
-- perk is 10% or more and the caps make room for them. The switch is read here (CrateRules.bigOn), in petExtra and
-- cap, so every line shown and every number used agree; `big` is for tests.
PerkRules.BIG_PETS = table.freeze({
	Clover = table.freeze({}),
	Ghost = table.freeze({ patience = 0.1 }),
	Ooze = table.freeze({ speed = 0.1 }),
	Glitch = table.freeze({ rarer = 0.1 }),
	Starcoat = table.freeze({ patience = 0.1 }),
	Angler = table.freeze({ rarer = 0.1 }),
	Nebula = table.freeze({ patience = 0.15 }),
	Dragon = table.freeze({ rarer = 0.1, helperSpeed = 0.1 }),
	Midas = table.freeze({ rarer = 0.1 }),
	Pompom = table.freeze({ speed = 0.1 }),
	Snooze = table.freeze({ patience = 0.1 }),
	Jingle = table.freeze({}),
	Blaze = table.freeze({ rarer = 0.15, helperSpeed = 0.15 }),
}) :: { [string]: { [string]: number } }
PerkRules.BIG_CAPS = table.freeze({
	rarer = 0.3,
	patience = 0.35,
	speed = 0.25,
	helperSpeed = 0.2,
}) :: { [string]: number }

-- (switch crateKinds, issue 1892; Design-Agent's table in features/crate-types.md) A Garden or Royal pet has one
-- power in place of tips (CrateRules.POWERS), by its rarity, the same with bigSteps on or off:
--   speed  beside the player their hand washes go this much faster (the `speed` perk); beside a helper that
--          helper's washes do (workerSpeed)
--   luck   rarer cats visit (the `rarer` perk), wherever the pet sits
-- Stars multiply it as they do every line. With the switch on the two speed caps make room for the spec's 30%.
PerkRules.POWER = table.freeze({
	speed = table.freeze({
		Common = 0.03,
		Uncommon = 0.05,
		Rare = 0.08,
		Epic = 0.12,
		Legendary = 0.16,
	}),
	luck = table.freeze({ Uncommon = 0.02, Rare = 0.04, Epic = 0.06, Legendary = 0.1 }),
}) :: { [string]: { [string]: number } }
PerkRules.POWER_PERK = table.freeze({ speed = "speed", luck = "rarer" }) :: { [string]: string }
PerkRules.POWER_SPEED_CAP = 0.3

-- A power pet's perk and its share at one star: ("speed", 0.08). Nil for a pet that gives tips.
function PerkRules.power(kind: string): (string?, number)
	local power = CrateRules.POWERS[kind]
	local rarity = CrateRules.rarityOf(kind)
	if power == nil or rarity == nil then
		return nil, 0
	end
	return PerkRules.POWER_PERK[power], PerkRules.POWER[power][rarity] or 0
end

-- (switch rarityLadder, issue 3761; Derek 2026-12-21: "make legendary pets much better ... almost always better
-- rarities should have better stats then previous") With the switch on every pet has all four extra perks at least
-- LADDER_FLOOR[rarity], so each rarity's every line is at least the best of the rarity below at one star (Common's
-- best is Ghost's 10% patience, Uncommon's 10%, Rare's Nebula 15% patience, Epic's 20%). A Legendary's own perks
-- (Blaze's rare cats and helpers, King's and Queen's luck, Bloom's and Solstice's speed) are its signature: twice
-- its old share, at least LADDER_SIGNATURE. Tips are CrateRules.LADDER_BOOST. The caps make room (LADDER_CAPS; hand
-- speed stays lower so mud still takes real scrubbing). tests/specs/RarityLadder.spec.luau proves the ladder.
PerkRules.LADDER_FLOOR = table.freeze({
	Common = 0,
	Uncommon = 0.1,
	Rare = 0.12,
	Epic = 0.2,
	Legendary = 0.3,
}) :: { [string]: number }
PerkRules.LADDER_SIGNATURE = 0.45
PerkRules.LADDER_CAPS = table.freeze({
	rarer = 0.6,
	patience = 0.6,
	speed = 0.4,
	helperSpeed = 0.6,
}) :: { [string]: number }

-- (switch petTrim, issue 3873; Derek 2026-12-22: "not every pet has to give like all 5 buffs save that for mainly
-- legendary", "tone down uncommon->epic pets to only be like 2-3 buffs max") With the ladder on, a pet below
-- Legendary gives its tips and only the perks named here, each TRIM_SHARE[rarity]: a Common its tips alone, an
-- Uncommon or Rare one perk (2 buffs), an Epic two (3 buffs). Each pet keeps the perk it had before the ladder, a
-- Garden pet speed and a Royal pet rare cats (CrateRules.POWERS). Legendaries keep all five. The total still climbs
-- with every rarity (tests/specs/PetTrim.spec.luau). A new pet needs a line here, which the spec checks.
PerkRules.TRIM_FLAG = "petTrim"
PerkRules.TRIM_SHARE = table.freeze({ Common = 0, Uncommon = 0.1, Rare = 0.15, Epic = 0.2 }) :: {
	[string]: number,
}
PerkRules.TRIM_PERKS = table.freeze({
	-- Uncommon
	Ooze = table.freeze({ "speed" }),
	Glitch = table.freeze({ "rarer" }),
	Starcoat = table.freeze({ "patience" }),
	Petal = table.freeze({ "speed" }),
	Bumble = table.freeze({ "speed" }),
	Page = table.freeze({ "rarer" }),
	Duchess = table.freeze({ "rarer" }),
	Pom = table.freeze({ "helperSpeed" }),
	Tassel = table.freeze({ "patience" }),
	-- Rare
	Angler = table.freeze({ "rarer" }),
	Nebula = table.freeze({ "patience" }),
	Fern = table.freeze({ "speed" }),
	Finn = table.freeze({ "speed" }),
	Knight = table.freeze({ "rarer" }),
	Jester = table.freeze({ "rarer" }),
	Frost = table.freeze({ "helperSpeed" }),
	Sleet = table.freeze({ "patience" }),
	-- Epic
	Dragon = table.freeze({ "rarer", "helperSpeed" }),
	Pearl = table.freeze({ "patience", "speed" }),
	Midas = table.freeze({ "rarer", "helperSpeed" }),
	Pompom = table.freeze({ "patience", "speed" }),
	Snooze = table.freeze({ "patience", "speed" }),
	Jingle = table.freeze({ "patience", "helperSpeed" }),
	Thorn = table.freeze({ "speed", "helperSpeed" }),
	Lotus = table.freeze({ "patience", "speed" }),
	Prince = table.freeze({ "rarer", "helperSpeed" }),
	Princess = table.freeze({ "rarer", "patience" }),
	Icicle = table.freeze({ "patience", "helperSpeed" }),
}) :: { [string]: { string } }

-- Whether pets below Legendary keep only their own perks: `on` when given (a test), the switch otherwise.
function PerkRules.trimOn(on: boolean?): boolean
	if on ~= nil then
		return on
	end
	return LiveFlags.isOn(PerkRules.TRIM_FLAG)
end

-- A pet's extra perks at one star before the ladder, as the switches make them; nil for a kind with no entry.
local function ownExtra(kind: string, big: boolean?): { [string]: number }?
	local perk, share = PerkRules.power(kind)
	if perk then
		return { [perk] = share }
	end
	return (if CrateRules.bigOn(big) then PerkRules.BIG_PETS else PerkRules.PETS)[kind]
end

-- A pet's extra perks at one star, as the switches make them; nil for a kind with no entry. `ladder` and `trim` are
-- for tests.
function PerkRules.petExtra(
	kind: string,
	big: boolean?,
	ladder: boolean?,
	trim: boolean?
): { [string]: number }?
	local own = ownExtra(kind, big)
	local rarity = CrateRules.rarityOf(kind)
	if not CrateRules.ladderOn(ladder) or rarity == nil then
		return own
	end
	local out: { [string]: number } = {}
	if rarity ~= "Legendary" and PerkRules.trimOn(trim) then
		local perks: { string } = PerkRules.TRIM_PERKS[kind] or {}
		for _, perk in perks do
			out[perk] = PerkRules.TRIM_SHARE[rarity] or 0
		end
		return out
	end
	local floor = PerkRules.LADDER_FLOOR[rarity] or 0
	for _, perk in PerkRules.EXTRA do
		local mine = if own then own[perk] or 0 else 0
		if rarity == "Legendary" and mine > 0 then
			mine = math.max(mine * 2, PerkRules.LADDER_SIGNATURE)
		end
		local share = math.max(mine, floor)
		if share > 0 then
			out[perk] = share
		end
	end
	return out
end

-- The most `perk` gives from pets and the Cat Index together, as the switch makes it. (crateKinds) The two speeds
-- may reach POWER_SPEED_CAP; `kinds` is for tests. (rarityLadder) LADDER_CAPS; `ladder` is for tests.
function PerkRules.cap(perk: string, big: boolean?, kinds: boolean?, ladder: boolean?): number
	if CrateRules.ladderOn(ladder) then
		return PerkRules.LADDER_CAPS[perk] or 0
	end
	local cap = (if CrateRules.bigOn(big) then PerkRules.BIG_CAPS else PerkRules.CAPS)[perk] or 0
	local power = if kinds ~= nil then kinds else CrateRules.kindsOn()
	if (perk == "speed" or perk == "helperSpeed") and power then
		cap = math.max(cap, PerkRules.POWER_SPEED_CAP)
	end
	return cap
end

-- (switch slotTrue, issue 4429) What a row's pets give of `perk` now, as the Pets window says it: their sum, never
-- more than the most that counts (cap), so no row promises "+90% wash" when 40% is all a player gets. With the switch
-- off, as it was: the plain sum. `on` is for tests.
PerkRules.TRUE_FLAG = "slotTrue"
function PerkRules.shown(perk: string, share: number, on: boolean?): number
	local real = if on ~= nil then on else LiveFlags.isOn(PerkRules.TRUE_FLAG)
	return if real then math.min(share, PerkRules.cap(perk)) else share
end

-- Player attribute: the share faster the player's hand wash steps go (the capped `speed`), nil with none. The
-- server sets it; ScrubController reads it.
PerkRules.SPEED_ATTRIBUTE = "HandSpeed"

function PerkRules.none(): Perks
	return { tips = 0, rarer = 0, patience = 0, speed = 0, helperSpeed = 0 }
end

-- One pet's perks at `star`: its tips (CrateRules.boost) and its extra lines times the star.
function PerkRules.ofPet(
	kind: string,
	star: number,
	big: boolean?,
	ladder: boolean?,
	trim: boolean?
): Perks
	local out = PerkRules.none()
	out.tips = CrateRules.boost(kind, star, big, nil, ladder)
	local extra = PerkRules.petExtra(kind, big, ladder, trim)
	if extra == nil then
		return out
	end
	local times = CrateRules.STAR_TIMES[math.clamp(math.floor(star), 1, CrateRules.MAX_STAR)] or 1
	local into = out :: any
	for _, perk in PerkRules.EXTRA do
		into[perk] = (extra[perk] or 0) * times
	end
	return out
end

-- The perks of every pet in `slots` (the player's own slots) added together, with `more` on top (the Cat Index's
-- permanent bonuses), each extra kind at most its cap. Tips are the plain sum: their rules are CrateRules'.
-- (crateKinds) `every` is every slot that counts now (the helpers' too): a luck pet brings rarer cats from any of
-- them, so a Royal pet put beside a helper still does its one thing.
function PerkRules.total(
	pets: { CrateRules.Pet },
	slots: { string },
	more: Perks?,
	big: boolean?,
	every: { string }?
): Perks
	local out = PerkRules.none()
	local into = out :: any
	for _, pet in pets do
		if pet.slot ~= nil and table.find(slots, pet.slot) then
			local one = PerkRules.ofPet(pet.kind, pet.star, big) :: any
			out.tips += one.tips
			for _, perk in PerkRules.EXTRA do
				into[perk] += one[perk]
			end
		elseif
			pet.slot ~= nil
			and every ~= nil
			and table.find(every, pet.slot)
			and CrateRules.POWERS[pet.kind] == "luck"
		then
			out.rarer += PerkRules.ofPet(pet.kind, pet.star, big).rarer
		end
	end
	if more then
		local add = more :: any
		out.tips += more.tips
		for _, perk in PerkRules.EXTRA do
			local share = add[perk]
			if type(share) == "number" and share == share and share > 0 then
				into[perk] += share
			end
		end
	end
	for _, perk in PerkRules.EXTRA do
		into[perk] = math.min(into[perk], PerkRules.cap(perk, big))
	end
	return out
end

-- (crateKinds) How much faster the helper with `slots` washes for the speed pets beside them: their shares added.
-- PerkRules.helperSeconds caps it together with the player's own helper speed.
function PerkRules.workerSpeed(pets: { CrateRules.Pet }, slots: { string }): number
	local total = 0
	for _, pet in pets do
		if
			pet.slot ~= nil
			and table.find(slots, pet.slot)
			and CrateRules.POWERS[pet.kind] == "speed"
		then
			total += PerkRules.ofPet(pet.kind, pet.star).speed
		end
	end
	return total
end

-- One Snow pet's share of more bells at `star` while a winter event runs; 0 for any other pet or time. `on` as below.
function PerkRules.bellsOf(kind: string, star: number, on: boolean?): number
	local rarity = CrateRules.rarityOf(kind)
	if rarity == nil or not CrateRules.isBellsPet(kind) or not CrateRules.bellsOn(on) then
		return 0
	end
	local times = CrateRules.STAR_TIMES[math.clamp(math.floor(star), 1, CrateRules.MAX_STAR)] or 1
	return (CrateRules.BELLS[rarity] or 0) * times
end

-- (switch snowCrate, issue 2673; spec features/snow-crate.md) The Snow pets' Bells bonus: while a winter event runs
-- each adds CrateRules.BELLS[rarity] times its star to the bells of every task, from any slot that counts (`every`,
-- like a Royal pet's luck), all together at most CrateRules.BELLS_CAP. `on` (tests; CrateRules.bellsOn when nil)
-- says whether an event runs; 0 when not. The daily cap and the booth gift are ChristmasRules', untouched.
function PerkRules.bells(pets: { CrateRules.Pet }, every: { string }, on: boolean?): number
	if not CrateRules.bellsOn(on) then
		return 0
	end
	local total = 0
	for _, pet in pets do
		if pet.slot ~= nil and table.find(every, pet.slot) then
			total += PerkRules.bellsOf(pet.kind, pet.star, on)
		end
	end
	return math.min(total, CrateRules.BELLS_CAP)
end

-- A share as its line writes it: whole percents plain ("5%"), anything else to one decimal place ("7.5%").
local function percentText(share: number): string
	local tenths = math.floor(share * 1000 + 0.5)
	if tenths % 10 == 0 then
		return `{tenths // 10}%`
	end
	return `{tenths / 10}%`
end

-- One pet's perks in words, tips first, one perk a line: { "+16% tips", "+5% rare cats", "+5% faster helpers" }.
function PerkRules.lines(kind: string, star: number, big: boolean?): { string }
	local perks = PerkRules.ofPet(kind, star, big) :: any
	local out: { string } = {}
	local bells = PerkRules.bellsOf(kind, star)
	if bells > 0 then
		-- (snowCrate) during a winter event a Snow pet's line is its bells
		table.insert(out, `+{percentText(bells)} {PerkRules.SAY.bells}`)
	end
	if perks.tips > 0 then
		table.insert(out, `+{percentText(perks.tips)} {PerkRules.SAY.tips}`)
	end
	for _, perk in PerkRules.EXTRA do
		if perks[perk] > 0 then
			table.insert(out, `+{percentText(perks[perk])} {PerkRules.SAY[perk]}`)
		end
	end
	return out
end

-- How many times as fast the hand goes for the Player attribute SPEED_ATTRIBUTE's value: 1 for nothing or anything
-- that is not a share, never more than the cap allows (the client trusts no more than this from an attribute).
function PerkRules.hand(raw: unknown, big: boolean?): number
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 then
		return 1
	end
	return 1 + math.min(raw, PerkRules.cap("speed", big))
end

-- A helper's wash time with the player's `share` of helper speed: 10% faster is the time over 1.1.
function PerkRules.helperSeconds(seconds: number, share: number, big: boolean?): number
	if share ~= share or share <= 0 then
		return seconds
	end
	return seconds / (1 + math.min(share, PerkRules.cap("helperSpeed", big)))
end

return table.freeze(PerkRules)
