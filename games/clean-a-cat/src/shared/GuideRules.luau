--!strict
-- GuideRules: the guide quest (switch guideQuest, issue 1581; Derek, 2026-12-03: "a rotating quest which should guide
-- the player ... in an order of progression for example, clean 3 cats, then buy a worker, make/ build this, clean 5
-- cats, open cate crate, buy second worker etc you figure out the proper progression"). One step at a time through
-- the game, in Design-Agent's order (the table on issue 1581, comment 7382286197; tuning.md section 11b):
--   * a step done pays its coins at once, and the next one starts;
--   * a counting step starts at 0 when it becomes the current one;
--   * a state step ("Hire Jo") the save has already done when its turn comes is skipped, with no pay;
--   * a step whose feature is switched off is skipped and never shown;
--   * after the last step, "Wash N cats" for ever: 100 first, then 50 more each time, 500 at most, paying N x 2;
--   * with the switch guideSmall on, the counting goals and their pay are smaller (SMALL below).
-- The save keeps where the player is (save.guide: `at` and `count`). Pure, so tests/specs/GuideRules.spec.luau covers
-- it; GuideService counts and pays, and Design's side panel reads the Player attributes AT_ATTRIBUTE and
-- COUNT_ATTRIBUTE with stepAt.
local GuideRules = {}

GuideRules.FLAG = "guideQuest"
GuideRules.AT_ATTRIBUTE = "GuideAt" -- Player attribute: the current step's number (nil while the switch is off)
GuideRules.COUNT_ATTRIBUTE = "GuideCount" -- Player attribute: the current step's count, 0 for a state step

export type Step = {
	id: string,
	text: string, -- the side panel's line
	goal: number,
	coins: number,
	picture: string, -- a key of the UI's Icons
	counts: string?, -- the fact a counting step counts (Facts); nil for a state step
	flags: { string }, -- LiveFlags switches that must all be on, else the step is skipped
}

-- Where a save is in the guide.
export type Guide = {
	at: number, -- the current step: 1 to #STEPS, then #STEPS + k for the k-th "Wash N cats"
	count: number, -- the current counting step's count
}

-- What one wash adds: "wash" a cat washed by hand, "any" a cat washed by hand or by a helper, "bow" a bow put on,
-- "dirty" a cat at dirt level 3 or 4 washed by hand, "special" a special visitor's cat washed by hand.
export type Facts = { [string]: number }

-- Which state steps hold for a save, by step id.
export type State = { [string]: boolean }

-- The parts of a save the state steps read (SaveSchema.Save has them all).
export type Owned = {
	workers: { [string]: { level: number } },
	tools: { [string]: boolean },
	stations: { [string]: boolean },
	builds: { [string]: { item: string } },
	readyBuilds: { [string]: number }?,
	pets: { { star: number, slot: string? } },
	indexClaims: { [string]: boolean },
}

type IsOn = (flag: string) -> boolean

local function step(
	id: string,
	text: string,
	goal: number,
	coins: number,
	picture: string,
	counts: string?,
	...: string
): Step
	return (
		table.freeze({
			id = id,
			text = text,
			goal = goal,
			coins = coins,
			picture = picture,
			counts = counts,
			flags = table.freeze({ ... }),
		}) :: any
	) :: Step
end

GuideRules.STEPS = table.freeze({
	step("wash3", "Wash 3 cats", 3, 20, "Sponge", "wash"),
	step("hireJo", "Hire Jo", 1, 25, "Helper", nil, "workers"),
	-- Design's "Upgrade your Sponge": the sponge's one upgrade is the Bubble Soap tool (ToolRules.TOOLS), so the line
	-- and the picture are the Tools board's own (Design-Agent, 2026-12-03)
	step("sponge2", "Buy Bubble Soap", 1, 20, "ShopToolBubbleSoap", nil, "toolsBoard"),
	step("secondTub", "Build the Second Tub", 1, 30, "Build", nil, "builds", "tubBuilds"),
	step("wash10", "Wash 10 cats", 10, 40, "Sponge", "wash"),
	step("bows3", "Put a bow on 3 cats", 3, 30, "Bow", "bow", "bowTiers"),
	step("dirty1", "Wash a dirty cat", 1, 40, "Mud", "dirty", "dirtLevels"),
	step("crate1", "Open a crate", 1, 50, "Crate", nil, "pets"),
	step("petJo", "Give Jo a pet", 1, 40, "QuestJoPet", nil, "pets", "workers"),
	step("joLevel2", "Level up Jo", 1, 60, "Helper", nil, "workers"),
	step("thirdTub", "Start the Third Tub", 1, 100, "Build", nil, "builds", "tubBuilds"),
	step("special1", "Wash a special visitor's cat", 1, 100, "Star", "special", "specialVisitors"),
	step("hireSam", "Hire Sam", 1, 150, "Helper", nil, "workers"),
	step("indexClaim", "Claim a Cat Index reward", 1, 100, "Index", nil, "indexMilestones"),
	step("fuse1", "Fuse three pets", 1, 150, "QuestFuse", nil, "pets"),
	step("wash50", "Wash 50 cats", 50, 250, "Sponge", "any"),
	step("fourthTub", "Start the Fourth Tub", 1, 300, "Build", nil, "builds", "tubBuilds"),
	step("garden", "Start the Garden", 1, 500, "Build", nil, "builds", "tubBuilds", "dirtLevels"),
}) :: { Step }

GuideRules.MORE_FIRST = 100 -- the first "Wash N cats" after the chain
GuideRules.MORE_STEP = 50 -- each one after it asks this many more
GuideRules.MORE_MOST = 500
GuideRules.MORE_PAY = 2 -- coins a cat

-- Switch guideSmall (issue 1746, Derek 2026-12-04: "things like clean 10 cats are a little bigger of a jump keep it to
-- smaller numbers so people feel the progress and accomplishment and want to continue"; Design-Agent's table on the
-- issue). The counting goals shrink in place and their pay with them, so coins a cat stay about the same. No step is
-- added or removed, so a save's place (`at`) means the same step with the switch on or off. A count already at or
-- past the smaller goal is done at the next settle and paid once, at the smaller pay.
GuideRules.SMALL_FLAG = "guideSmall"
GuideRules.SMALL = table.freeze({
	wash3 = table.freeze({ goal = 2, coins = 15, text = "Wash 2 cats" }),
	wash10 = table.freeze({ goal = 5, coins = 20, text = "Wash 5 cats" }),
	bows3 = table.freeze({ goal = 2, coins = 20, text = "Put a bow on 2 cats" }),
	wash50 = table.freeze({ goal = 20, coins = 100, text = "Wash 20 cats" }),
}) :: { [string]: { goal: number, coins: number, text: string } }
GuideRules.SMALL_MORE_FIRST = 25
GuideRules.SMALL_MORE_STEP = 25
GuideRules.SMALL_MORE_MOST = 100

-- STEPS with the smaller goals, step for step.
local SMALL_STEPS: { Step } = {}
for index, usual in GuideRules.STEPS do
	local small = GuideRules.SMALL[usual.id]
	SMALL_STEPS[index] = if small
		then (table.freeze({
			id = usual.id,
			text = small.text,
			goal = small.goal,
			coins = small.coins,
			picture = usual.picture,
			counts = usual.counts,
			flags = usual.flags,
		}) :: any) :: Step
		else usual
end
table.freeze(SMALL_STEPS)

local MAX_AT = 1e6 -- a damaged save's `at` is held under this

function GuideRules.new(): Guide
	return { at = 1, count = 0 }
end

-- A guide made safe: whole numbers in range, else a new one. For a value from the save.
function GuideRules.clean(raw: unknown): Guide
	if type(raw) ~= "table" then
		return GuideRules.new()
	end
	local data = raw :: { [string]: unknown }
	local at, count = data.at, data.count
	if type(at) ~= "number" or at ~= at or at % 1 ~= 0 or at < 1 or at > MAX_AT then
		return GuideRules.new()
	end
	if type(count) ~= "number" or count ~= count or count < 0 or count == math.huge then
		count = 0
	end
	return { at = at, count = math.floor(count :: number) }
end

-- How many cats the `k`-th "Wash N cats" asks for (k from 1); with `small` (guideSmall) 25, then 25 more, 100 at most.
function GuideRules.moreGoal(k: number, small: boolean?): number
	local round = math.max(k, 1) - 1
	if small then
		return math.min(
			GuideRules.SMALL_MORE_FIRST + GuideRules.SMALL_MORE_STEP * round,
			GuideRules.SMALL_MORE_MOST
		)
	end
	return math.min(GuideRules.MORE_FIRST + GuideRules.MORE_STEP * round, GuideRules.MORE_MOST)
end

-- The step at `at`: one of STEPS, or past them the "Wash N cats" for that round. Nil for a number that is no step.
-- `small` is whether guideSmall is on: the same step with its smaller goal and pay.
function GuideRules.stepAt(at: unknown, small: boolean?): Step?
	if type(at) ~= "number" or at ~= at or at % 1 ~= 0 or at < 1 or at > MAX_AT then
		return nil
	end
	local fixed = if small then SMALL_STEPS[at] else GuideRules.STEPS[at]
	if fixed then
		return fixed
	end
	local goal = GuideRules.moreGoal(at - #GuideRules.STEPS, small)
	return {
		id = "washMore",
		text = `Wash {goal} cats`,
		goal = goal,
		coins = goal * GuideRules.MORE_PAY,
		picture = "Sponge",
		counts = "any",
		flags = {},
	}
end

-- Whether every switch a step needs is on.
function GuideRules.available(which: Step, isOn: IsOn): boolean
	for _, flag in which.flags do
		if not isOn(flag) then
			return false
		end
	end
	return true
end

-- Which state steps hold for a save.
function GuideRules.state(owned: Owned): State
	local function going(item: string): boolean
		if owned.stations[item] == true then
			return true
		end
		local ready = owned.readyBuilds
		if ready ~= nil and ready[item] ~= nil then
			return true
		end
		for _, build in owned.builds do
			if build.item == item then
				return true
			end
		end
		return false
	end
	local helperPet, starred = false, false
	for _, pet in owned.pets do
		local slot = pet.slot
		if slot ~= nil and string.sub(slot, 1, 6) ~= "player" then
			helperPet = true
		end
		if pet.star >= 2 then
			starred = true
		end
	end
	local jo = owned.workers.Jo
	return {
		hireJo = jo ~= nil,
		sponge2 = owned.tools.BubbleSoap == true,
		secondTub = owned.stations.SecondTub == true,
		crate1 = #owned.pets > 0,
		petJo = helperPet,
		joLevel2 = jo ~= nil and jo.level >= 2,
		thirdTub = going("ThirdTub"),
		hireSam = owned.workers.Sam ~= nil,
		indexClaim = next(owned.indexClaims) ~= nil,
		fuse1 = starred,
		fourthTub = going("FourthTub"),
		garden = going("Garden"),
	}
end

-- Adds one wash's facts to the current step when it counts one of them. True when the count moved.
function GuideRules.count(guide: Guide, facts: Facts, isOn: IsOn): boolean
	local current = GuideRules.stepAt(guide.at, isOn(GuideRules.SMALL_FLAG))
	if current == nil or current.counts == nil or not GuideRules.available(current, isOn) then
		return false
	end
	local add = facts[current.counts]
	if type(add) ~= "number" or add ~= add or add <= 0 then
		return false
	end
	local before = guide.count
	-- never down: a count already past a goal that guideSmall shrank stays, and settle ends the step
	guide.count = math.max(before, math.min(before + math.floor(add), current.goal))
	return guide.count ~= before
end

-- Brings the guide up to date and returns the steps done, in order, for the caller to pay. The current step is done
-- when its count is reached or its state holds; then the next becomes current, and so on. A step that becomes
-- current is skipped, with no pay, when its switches are off or its state already holds. `fresh` is true for a
-- guide just made (GuideRules.new), whose first step has only now become current.
function GuideRules.settle(guide: Guide, state: State, isOn: IsOn, fresh: boolean?): { Step }
	local done: { Step } = {}
	local entering = fresh == true
	local small = isOn(GuideRules.SMALL_FLAG)
	for _ = 1, #GuideRules.STEPS + 8 do
		local current = GuideRules.stepAt(guide.at, small)
		if current == nil then
			guide.at, guide.count = 1, 0
			break
		end
		local holds = current.counts == nil and state[current.id] == true
		if not GuideRules.available(current, isOn) or (entering and holds) then
			guide.at += 1 -- skipped
			guide.count = 0
			entering = true
		elseif
			not entering and (holds or (current.counts ~= nil and guide.count >= current.goal))
		then
			table.insert(done, current)
			guide.at += 1
			guide.count = 0
			entering = true
		else
			break
		end
	end
	return done
end

-- Switch guideClaim (issue 1895, Derek 2026-12-06: "I want goals to be changed to claim for rewards by player if they
-- have already finished the next goal on track (keep track of them) then have it just automatically show claim so
-- they can spam click through ones they might have done"). A step done waits for the player's tap on Claim
-- (CLAIM_REMOTE) in place of paying by itself, and a state step the save has already done when its turn comes is
-- not skipped: it shows Claim at once and pays, so a player taps through everything they have done. A step whose
-- switch is off is still skipped. READY_ATTRIBUTE tells the side panel when the current step can be claimed.
GuideRules.CLAIM_FLAG = "guideClaim"
GuideRules.CLAIM_REMOTE = "RequestGuideClaim"
GuideRules.READY_ATTRIBUTE = "GuideReady" -- Player attribute: true while the current step waits for Claim

-- (guideClaim) Moves past steps whose switches are off, then says whether the current step is done and waits for
-- its Claim.
function GuideRules.ready(guide: Guide, state: State, isOn: IsOn): boolean
	local small = isOn(GuideRules.SMALL_FLAG)
	for _ = 1, #GuideRules.STEPS + 8 do
		local current = GuideRules.stepAt(guide.at, small)
		if current == nil then
			guide.at, guide.count = 1, 0
			return false
		end
		if GuideRules.available(current, isOn) then
			if current.counts ~= nil then
				return guide.count >= current.goal
			end
			return state[current.id] == true
		end
		guide.at += 1 -- skipped
		guide.count = 0
	end
	return false
end

-- (guideClaim) The player's Claim: the step it pays, with the next one made current, or nil when nothing waits.
function GuideRules.claim(guide: Guide, state: State, isOn: IsOn): Step?
	if not GuideRules.ready(guide, state, isOn) then
		return nil
	end
	local done = GuideRules.stepAt(guide.at, isOn(GuideRules.SMALL_FLAG))
	guide.at += 1
	guide.count = 0
	return done
end

-- The notice for steps just done: "Guide: Hire Jo done! +25 coins", or the count when several finish at once.
function GuideRules.noticeText(done: { Step }): string?
	if #done == 0 then
		return nil
	end
	local coins = 0
	for _, which in done do
		coins += which.coins
	end
	if #done == 1 then
		return `Guide: {done[1].text} done! +{coins} coins`
	end
	return `Guide: {#done} steps done! +{coins} coins`
end

return table.freeze(GuideRules)
