--!strict
-- LaterStepRules: the later wash steps a cat takes after the fluff and before the bows (#267): the Bubble Bath for a
-- smell and the Pawdicure for long claws. Pure functions for ScrubController and the specs. The numbers are drafts
-- in WashDraft. These steps are only a look on the player's device: the server pays from the save, as for the dryer.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local WashDraft = require(script.Parent:WaitForChild("WashDraft"))

local LaterStepRules = {}

-- The later needs this cat's wash goes through, in the wash's order: each one it needs whose station is built (not
-- in `locked`) and that is on (CatRules.needOn: its switch, or the dirt levels').
function LaterStepRules.steps(
	needs: { CatRules.Need },
	locked: { CatRules.Need },
	isOn: (flag: string) -> boolean
): { CatRules.Need }
	local out: { CatRules.Need } = {}
	for _, need in CatRules.LATER_NEEDS do
		if
			table.find(needs, need) ~= nil
			and table.find(locked, need) == nil
			and CatRules.needOn(need, isOn)
		then
			table.insert(out, need)
		end
	end
	return out
end

-- (switch stepOrder, issue 1721 part A) Derek on 2026-12-04: "the minigames seem a little off in order of things":
-- clean off the dirt, soap, rinse, then "a brush fur to be pretty", then a bow and picture. With the switch the bath
-- and the claws come before the brush: scrub, soap, rinse, claws, brush, bow, picture. The same steps and the same
-- count; only the order. Nothing changes on the server: it checks the scrub, the brush strokes, the bow and the
-- photo in the order it always has, and the bath and the claws are a look on the player's device either way.
LaterStepRules.ORDER_FLAG = "stepOrder"
-- In a wash's plan (ScrubController.plan) while that order is in use, so the step bar draws the same order.
LaterStepRules.BRUSH_LAST = "brushLast"

-- (switch foamSplit, issue 2074) Derek on 2026-12-08: "scrubbing mud off and putting foam on the cat should be 2
-- separate steps". Design-Agent's rules: the scrub only takes the mud off; right after it comes Foam up with the soap
-- bar, then the rinse, for every customer cat. So the bath ("smell") joins every customer's later steps, first, and
-- the later steps come before the brush (as stepOrder has them). Suds the kitten keeps his own short wash.
LaterStepRules.SPLIT_FLAG = "foamSplit"

-- Whether a cat's wash splits the foam out of the scrub: the switch on and not the kitten.
function LaterStepRules.splits(mascot: boolean, isOn: (flag: string) -> boolean): boolean
	return not mascot and isOn(LaterStepRules.SPLIT_FLAG)
end

-- `later` (LaterStepRules.steps) with the bath first when the wash `splits`; else `later` as it is. Never twice.
function LaterStepRules.split(later: { CatRules.Need }, splits: boolean): { CatRules.Need }
	if not splits then
		return later
	end
	local out: { CatRules.Need } = { "smell" }
	for _, need in later do
		if need ~= "smell" then
			table.insert(out, need)
		end
	end
	return out
end

-- The stage a cat is at (SpaRules.Stage) while its later steps run: fluffed, or clean when they come before the brush.
function LaterStepRules.at(brushLast: boolean): string
	return if brushLast then "clean" else "fluffed"
end

-- Whether a drag on the cat brushes it: the cat is clean, no later step is under way and, when the later steps come
-- first, none of them is still to come (`left` of them are).
function LaterStepRules.canBrush(
	stage: string,
	step: string?,
	left: number,
	brushLast: boolean
): boolean
	return stage == "clean" and step == nil and (not brushLast or left <= 0)
end

-- The step bar's order: the places of `stages` (the HUD's names, in today's order) as they are drawn. With
-- `brushLast` the brush ("clean") moves to just after the last later step ("bath", "claws"); else nothing moves.
function LaterStepRules.barOrder(stages: { string }, brushLast: boolean): { number }
	local out: { number } = {}
	for index in stages do
		table.insert(out, index)
	end
	if not brushLast then
		return out
	end
	local brush = table.find(stages, "clean")
	local last = 0
	for index, stage in stages do
		if stage == "bath" or stage == "claws" then
			last = index
		end
	end
	if brush == nil or brush > last then
		return out -- no brush, no later step (last is 0), or the brush is after them already
	end
	table.remove(out, brush)
	table.insert(out, last, brush) -- `last` moved down one place when the brush left, so this is just after it
	return out
end

-- (switch rareSteps, issue 1721 part D, was 1728) Derek on 2026-12-04 asked for rarer cats to be a bigger job.
-- Design-Agent: one finishing step for Epic, Legendary and special cats only, the perfume spritz, after the bow and
-- before the picture: hold on the cat for about 2 seconds while a pink mist puffs. Like the bath and the claws it is
-- only a look on the player's device: the server's order (bow, then photo) and what it pays do not change, and the
-- wash score's clock already stopped at the bow, so the step never costs a star.
LaterStepRules.PERFUME_FLAG = "rareSteps"
LaterStepRules.PERFUME = "perfume" -- the step's name in the wash plan, on the step bar and for its bar
LaterStepRules.PERFUME_SECONDS = 2 -- of holding on the cat
-- (switch perfumeAim, issue 2599) a press whose ray passes within this share of the cat's biggest size from his middle
-- sprays as if it were on him (0.5 is his box's edge, so 0.8 reaches a good way round him)
LaterStepRules.PERFUME_NEAR = 0.8
LaterStepRules.PERFUME_PUFF = 0.4 -- seconds of holding between two puffs of mist
LaterStepRules.PERFUME_RARITIES =
	table.freeze({ Epic = true, Legendary = true }) :: { [string]: boolean }

-- Whether a cat of `kind` gets the perfume: the switch on, and an Epic, a Legendary or a special visitor's cat.
-- Never the kitten, and never a cat that is not on the roster.
function LaterStepRules.perfumed(
	kind: string?,
	mascot: boolean,
	isOn: (flag: string) -> boolean
): boolean
	if kind == nil or mascot or not isOn(LaterStepRules.PERFUME_FLAG) then
		return false
	end
	if CatRules.isSpecial(kind) then
		return true
	end
	local rarity = CatRules.rarityOf(kind)
	return rarity ~= nil and LaterStepRules.PERFUME_RARITIES[rarity] == true
end

-- The seconds held after `dt` more of holding on the cat: never back, never past PERFUME_SECONDS, and one frame
-- counts for at most a tenth of a second, so a frozen frame does not finish the step by itself.
function LaterStepRules.spritz(held: number, dt: number): number
	if held ~= held or dt ~= dt or dt <= 0 then
		return math.clamp(if held == held then held else 0, 0, LaterStepRules.PERFUME_SECONDS)
	end
	return math.clamp(held + math.min(dt, 0.1), 0, LaterStepRules.PERFUME_SECONDS)
end

-- The perfume's bar, 0 to 1, and whether the step is done.
function LaterStepRules.spritzFill(held: number): number
	return math.clamp(held / LaterStepRules.PERFUME_SECONDS, 0, 1)
end

function LaterStepRules.spritzDone(held: number): boolean
	return held >= LaterStepRules.PERFUME_SECONDS - 1e-6
end

-- Whether a puff of mist is due between `before` and `after` seconds held: one at the first moment of holding, then
-- one every PERFUME_PUFF.
function LaterStepRules.puffDue(before: number, after: number): boolean
	if after <= before then
		return false
	end
	return before <= 0
		or math.floor(after / LaterStepRules.PERFUME_PUFF)
			> math.floor(before / LaterStepRules.PERFUME_PUFF)
end

-- How many of `count` suds puffs a swirl of `travel` studs has cleared: all of them at `full` studs
-- (WashDraft.SWIRL_TRAVEL when nil; WashPace's with the switch washPace).
function LaterStepRules.sudsGone(travel: number, count: number, full: number?): number
	if count <= 0 then
		return 0
	end
	return math.clamp(math.floor(travel / (full or WashDraft.SWIRL_TRAVEL) * count), 0, count)
end

-- The step whose tool shows on the cat (ToolOnCat.modelFor): the shower ("rinse") only while the Bubble Bath's foam
-- is being sprayed off, else the step itself. `rinsing` is the bath's own mark; it must never carry the shower into
-- a later step (issue 1924, Derek 2026-12-06: Brush the fur showed the shower head after a bath).
function LaterStepRules.toolStep(step: string?, rinsing: boolean?): string?
	if step == "smell" and rinsing == true then
		return "rinse"
	end
	return step
end

-- True once a press held from `since` has lasted `hold` seconds (WashDraft.CLAW_HOLD when nil) at `now`.
function LaterStepRules.held(since: number, now: number, hold: number?): boolean
	return now - since >= (hold or WashDraft.CLAW_HOLD)
end

return table.freeze(LaterStepRules)
