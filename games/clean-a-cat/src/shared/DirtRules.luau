--!strict
-- DirtRules: how dirty a customer's cat is (switch dirtLevels; the owner's pick on the plan page, 2026-11-25: "the
-- cats look dirtier in their pictures the more dirty they are and take more steps to clean. Rarer the cat the more
-- likely its dirtier/has more steps but pays a lot more"). The server rolls a level from 1 to 4 for each customer
-- when it joins the line. The level decides:
--   * the mud and tangles on the cat: Model-Agent's dirty models carry every piece, each child Model with a
--     DirtLevel attribute, and the client takes away the pieces above the cat's level (trim);
--   * the later steps: level 2 adds the bath (lather and rinse), level 3 the claws as well, level 4 the most mud;
--   * the pay: the wash's coins times PAY[level] (the tip stays as it is).
-- With the switch on, every step kind is in the game from the start (the owner's `steps` pick): no step waits on a
-- station. The numbers are Design-Agent's starting values in docs/design/clean-a-cat/tuning.md, section 1 and
-- pay.dirt; change them there and here together. Pure, so tests/specs/DirtRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))

local DirtRules = {}

DirtRules.FLAG = CatRules.DIRT_FLAG
DirtRules.ATTRIBUTE = "DirtLevel" -- on each mud or tangle piece of a dirty model, and on the cat in the tub
DirtRules.LEVELS = 4

-- Percent per level (1 to 4) for each rarity; each row sums to 100. Rarer cats are more likely dirtier.
DirtRules.CHANCES = table.freeze({
	Common = table.freeze({ 55, 30, 12, 3 }),
	Uncommon = table.freeze({ 40, 35, 18, 7 }),
	Rare = table.freeze({ 25, 35, 28, 12 }),
	Epic = table.freeze({ 10, 30, 35, 25 }),
	Legendary = table.freeze({ 0, 15, 35, 50 }),
	Special = table.freeze({ 0, 0, 0, 100 }), -- dirt.chance.Special: always level 4
}) :: { [string]: { number } }

-- (switch rareSteps, issue 1721 part D, was 1728) Derek on 2026-12-04 asked for rarer cats to be a bigger job.
-- Design-Agent: an Epic is never level 1 (30, 40 and 30 for levels 2 to 4) and a Legendary is level 3 or 4 (40 and
-- 60). The other rarities keep CHANCES. The same switch gives Epic, Legendary and special cats the perfume step
-- (PerfumeRules).
DirtRules.BIG_FLAG = "rareSteps"
DirtRules.BIG_CHANCES = table.freeze({
	Epic = table.freeze({ 0, 30, 40, 30 }),
	Legendary = table.freeze({ 0, 0, 40, 60 }),
}) :: { [string]: { number } }

-- The later needs each level adds to the cat's rarity needs (CatRules.needs), in the wash's order.
DirtRules.EXTRA_NEEDS = table.freeze({
	table.freeze({}),
	table.freeze({ "smell" }),
	table.freeze({ "smell", "claws" }),
	table.freeze({ "smell", "claws" }),
}) :: { { CatRules.Need } }

-- A special visitor's cat (issue 510) is always this dirty.
DirtRules.SPECIAL_LEVEL = 4

-- The tutorial's customers, by their place in a new spa's first line (tuning dirt.tutorial): the first is level 1
-- (3 steps) and the second level 2 (4 steps); anyone after them rolls as usual.
DirtRules.TUTORIAL = table.freeze({ 1, 2 }) :: { number }

-- What the wash's coins are multiplied by at each level (tuning pay.dirt).
DirtRules.PAY = table.freeze({ 1, 1.25, 1.6, 2 }) :: { number }

-- A level made safe: a whole number from 1 to LEVELS, else nil. For a value from a remote or an attribute.
function DirtRules.clean(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw % 1 ~= 0 or raw < 1 or raw > DirtRules.LEVELS then
		return nil
	end
	return raw
end

-- One customer's dirt level. `random()` returns a number in [0, 1). `tutorialPlace` is the customer's place in a new
-- spa's first line (nil once the spa has served anyone): the first two get DirtRules.TUTORIAL's levels. A cat not on
-- the roster rolls like a common one.
function DirtRules.roll(
	name: string,
	random: () -> number,
	tutorialPlace: number?,
	isOn: ((flag: string) -> boolean)?
): number
	local fixed = if tutorialPlace then DirtRules.TUTORIAL[tutorialPlace] else nil
	if fixed then
		return fixed
	end
	local rarity = CatRules.rarityOf(name) or "Common"
	-- (rareSteps) an Epic or a Legendary rolls from the bigger table; the tutorial's levels above still win
	local big = if isOn ~= nil and isOn(DirtRules.BIG_FLAG)
		then DirtRules.BIG_CHANCES[rarity]
		else nil
	local chances = big or DirtRules.CHANCES[rarity]
	local pick = random() * 100
	local total = 0
	for level, percent in chances do
		total += percent
		if pick < total then
			return level
		end
	end
	return DirtRules.LEVELS
end

-- What a cat of `name` at `level` needs: its rarity's needs, then the level's later needs.
function DirtRules.needs(name: string, level: number): { CatRules.Need }
	local out = CatRules.needs(name)
	for _, need in DirtRules.EXTRA_NEEDS[DirtRules.clean(level) or 1] do
		if table.find(out, need) == nil then
			table.insert(out, need)
		end
	end
	return out
end

-- What `pay` comes to at `level`: the coins multiplied and rounded, the tip and the stars as they are.
function DirtRules.pay(pay: CatRules.Pay, level: number?): CatRules.Pay
	local times = DirtRules.PAY[DirtRules.clean(level) or 1]
	return {
		coins = math.floor(pay.coins * times + 0.5),
		tip = pay.tip,
		stars = pay.stars,
	}
end

-- How many steps a wash of these needs shows on the step bar: the scrub, the brush, the bath for a smell, the claws,
-- and the bow that ends every wash. The dryer is left out: it is a station's look, not a step the player does.
function DirtRules.steps(needs: { CatRules.Need }): number
	local count = 1 -- the bow
	for _, need in needs do
		if need ~= "wet" then
			count += 1
		end
	end
	return count
end

-- The hand steps the wash grade's clock divides by: every step on the bar but the bow. With `split` (switch foamSplit,
-- issue 2074) every customer's wash has the bath's Foam up and rinse, so a cat with no smell has one step more, as a
-- cat with a smell always had; the clock is never asked to cover a step it does not count.
function DirtRules.timedSteps(needs: { CatRules.Need }, split: boolean): number
	local count = DirtRules.steps(needs) - 1
	if split and table.find(needs, "smell") == nil then
		count += 1
	end
	return count
end

-- Whether a piece whose DirtLevel is `pieceLevel` stays on a cat at `level`: a piece with no level always stays.
function DirtRules.keeps(pieceLevel: unknown, level: number): boolean
	return type(pieceLevel) ~= "number" or pieceLevel <= level
end

-- (switch helperMud, issue 1763, Derek 2026-12-04: "shows the cat getting more and more clean with the helper cleaning
-- it") A helper's cat loses its mud in steps as the helper's bar (WorkerProgress, 0 to 1) fills: all of it on from 0
-- to HELPER_FROM (the soap), the top level going first, and none left from HELPER_TO (the rinse ends; the towel
-- follows). The same numbers as Motion-FX's HelperWash steps (SOAP_UNTIL, RINSE_UNTIL).
DirtRules.HELPER_FLAG = "helperMud"
DirtRules.HELPER_FROM = 0.12
DirtRules.HELPER_TO = 0.85

-- The dirt level a helper's cat shows at `progress` when it came in at `dirt` (1 to 4): `dirt` down to 0. A level of
-- 0 keeps no mud piece (DirtRules.keeps). A bad progress counts as 0; a bad dirt level as the most.
function DirtRules.helperLevel(dirt: number, progress: unknown): number
	local p = if type(progress) == "number" and progress == progress then progress else 0
	local done = math.clamp(
		(p - DirtRules.HELPER_FROM) / (DirtRules.HELPER_TO - DirtRules.HELPER_FROM),
		0,
		1
	)
	return math.clamp(math.ceil(dirt * (1 - done) - 1e-9), 0, dirt)
end

-- (switch heldDirt, issue 1153) A dirt level read from an attribute: a whole number 1 to 4, else nil (show the coat
-- as built).
function DirtRules.levelOf(value: unknown): number?
	if type(value) ~= "number" or value ~= value or value % 1 ~= 0 or value < 1 or value > 4 then
		return nil
	end
	return value
end

-- (switch lowDirt, issue 3787; Derek 2026-12-21: "on the lower dirt levels its not showing as much so fix that") A
-- level 1 cat kept only its paw mud and one brow corner smudge, and the paws sit under the tub's water or behind
-- the counter, so it read as nearly clean; level 2 added only a cheek, the bib and one leg. With the switch on, a few
-- front facing patches show one level sooner, in the same patch style as every tier (Derek 2026-12-16: dirt comes
-- off in patches): the right cheek and the bib or chest join level 1, the brow splat and the right side or flank join
-- level 2. Level 3 and 4 keep every piece they had, so they stay dirtier. By the piece's number (`_MudNN`), the same
-- on the sitting and the walking coat (assets/clean-a-cat/blender/dirt.py HEAD_COAT and COAT, MUD_LEVEL). The scrub
-- counts the pieces a cat keeps, so a level 1 wash has two more patches and a level 2 wash two more.
DirtRules.LOW_FLAG = "lowDirt"
DirtRules.LOW_PIECES = table.freeze({
	[1] = 1, -- the right cheek and its jaw drip (level 2 before)
	[7] = 1, -- the bib (sitting) or the dripping chest (walking) (level 2 before)
	[3] = 2, -- the splat on the brow (level 3 before)
	[10] = 2, -- the right side (sitting) or the right flank (walking) (level 3 before)
}) :: { [number]: number }
-- (lowDirt) how many more mud pieces a cat of each level keeps with the switch on than its MudAtLevel1 .. 4 say
DirtRules.LOW_EXTRA = table.freeze({ 2, 2, 0, 0 }) :: { number }

-- The level at which a piece named `name` with DirtLevel `pieceLevel` shows: `pieceLevel` as it is, or with `low`
-- (the switch lowDirt) the lower level LOW_PIECES gives a mud piece. A value that is not a level is returned as it
-- is (DirtRules.keeps keeps a piece with no level). Pure.
function DirtRules.lowLevel(name: string, pieceLevel: unknown, low: boolean): unknown
	if not low or type(pieceLevel) ~= "number" then
		return pieceLevel
	end
	local digits = string.match(name, "_Mud(%d+)$")
	local sooner = if digits then DirtRules.LOW_PIECES[tonumber(digits) :: number] else nil
	if sooner == nil then
		return pieceLevel
	end
	return math.min(pieceLevel, sooner)
end

-- The level at which `piece` (a mud or tangle Model of a dirty cat) shows, with the switch lowDirt as it is now.
-- Every trim of a dirty cat reads it, so the line, the counter, the carrier, a helper's stand and the tub agree.
function DirtRules.pieceLevel(piece: Instance): unknown
	return DirtRules.lowLevel(
		piece.Name,
		piece:GetAttribute(DirtRules.ATTRIBUTE),
		LiveFlags.isOn(DirtRules.LOW_FLAG)
	)
end

-- Takes the mud and tangle pieces above `level` off a fresh copy of a dirty model (as the tub and stand cats do).
-- A model without levels (Suds's loaf) is left as it is.
function DirtRules.trim(model: Instance, level: number)
	for _, piece in model:GetDescendants() do
		if piece:IsA("Model") and not DirtRules.keeps(DirtRules.pieceLevel(piece), level) then
			piece:Destroy()
		end
	end
end

return table.freeze(DirtRules)
