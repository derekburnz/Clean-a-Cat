--!strict
-- GoalFunnelRules (switch goalFunnel, issue 4010; Derek, 2026-12-22: "make a funnel that follows the goals to see what
-- goal people stop at"): the funnel goals_v1, once per save. Step 1 is the goal card's first goal showing, then one
-- step for each Next goal done, so the drop before a step is the players who stopped on that goal.
-- GoalFunnelService sends it.
--
-- STEPS is GuideRules.VARIETY in the order players get it with goalPace and toolLevels on. The spec fails when a goal
-- is added, removed or moved: a changed list needs a new funnel name (goals_v2), never an edit of a list that has sent.
--
-- Switch shampooEarly (issue 4293) puts the goals in another order, so it has a funnel of its own, goals_v2 (V2_STEPS):
-- that order, without the goals taken off the track (GuideRules.GONE). A save that has started goals_v1 stays out of
-- it: only a save on its first goal starts one.
--
-- Switch crateGoalGone (issue 4592) takes "Open 1 crate" off that order, so it has goals_v3 (V3_STEPS): goals_v2 without
-- open_more_crates. goals_v2 stops as goals_v3 starts, because Roblox takes ten funnels a day and all ten are used.
--
-- (issue 4612; Derek, 2026-12-25: "it says that there's a huge drop-off in wash first cats, but then onboarding v3 shows
-- something different") What counts as done:
--   * goals_v1 and goals_v2 read the save's place in its goals (save.guide.at), which moves when a goal is claimed. So a
--     player who washed the cat and left before the Claim looks like one who never washed it.
--   * goals_v3 counts a goal once it is finished, claimed or not (finishedAt), and with it every goal after it that is
--     finished too. It is for new players only: a save that started goals_v1 or goals_v2 stays out.
-- goals_v2 has sent on live, so it keeps its way of counting.
--
-- Switch questTen (issue 4759) is a list of its own (GuideRules.TEN), so it has goals_v4 (V4_STEPS): one step for each of
-- the ten. It counts as goals_v3 does and takes only saves that began no older goals funnel. goals_v3 stops as it starts.
--
-- Nothing here can change a goal or its pay. A goal the player's list does not have (goalVariety off), or that was passed because its switch was off or it
-- was already done, counts as done with the next goal done after it, so it never shows as a drop of its own.
-- Pure, so tests/specs/GoalFunnelRules.spec.luau covers it.
local CrateGoalRules = require(script.Parent:WaitForChild("CrateGoalRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local QuestClaimRules = require(script.Parent:WaitForChild("QuestClaimRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local GoalFunnelRules = {}

GoalFunnelRules.FLAG = "goalFunnel"
GoalFunnelRules.FUNNEL = "goals_v1"

export type Step = {
	name: string, -- the step's name in Creator Hub
	goal: string?, -- the GuideRules step id that is done at it; nil for the start
	also: string?, -- the id of the goal a switch puts in the same place
}

local function step(name: string, goal: string?, also: string?): Step
	return (table.freeze({ name = name, goal = goal, also = also }) :: any) :: Step
end

GoalFunnelRules.STEPS = table.freeze({
	step("first_goal_shown"),
	step("wash_first_cats", "wash1"),
	step("hire_jo", "hireJo"),
	step("open_play_gift", "playGift"),
	step("buy_bubble_soap", "sponge2"),
	step("build_second_tub", "secondTub"),
	step("claim_check_in_gift", "checkin"),
	step("find_your_gift", "findGift"),
	step("wash_special_visitor", "special1"),
	step("open_a_crate", "crate1"),
	step("give_jo_a_pet", "petJo"),
	step("visit_market", "visitStall"),
	step("build_waiting_chairs", "seats1"),
	step("build_wood_counter", "counter1"),
	step("upgrade_brush", "brush2", "wash5"), -- "Wash 5 cats" with toolLevels off
	step("wash_muddy_cats", "dirty1"),
	step("open_more_crates", "crates3"),
	step("claim_index_reward", "indexClaim"),
	step("level_up_jo", "joLevel2"),
	step("visit_top_players", "visitBoards"),
	step("reach_spa_level_2", "spaTier2"),
	step("open_cat_hotel", "hotel"),
	step("build_third_tub", "thirdTub"),
	step("visit_whats_new", "visitBoard"),
	step("hire_sam", "hireSam"),
	step("fuse_pets", "fuse1"),
	step("wash_more_cats", "wash20"),
	step("upgrade_counter", "counter2"),
	step("upgrade_seats", "seats2"),
	step("reach_spa_level_3", "spaTier3"),
	step("build_fourth_tub", "fourthTub"),
	step("start_garden", "garden"),
}) :: { Step }

-- (shampooGoal, issue 4167) a goal a switch swaps into another goal's place counts as that goal's step: "Use Bubble
-- Shampoo on a cat" stands where "Upgrade the Brush" does, so while that switch is on the step upgrade_brush is the
-- shampoo goal. Same place, so the funnel keeps its name.
GoalFunnelRules.SAME_PLACE = table.freeze({
	[ShampooGoalRules.STEP] = "brush2",
}) :: { [string]: string }

-- The goal whose funnel step the goal `id` counts as under the switches `isOn`: itself, a SAME_PLACE goal, or
-- (indexEarly, issue 4182) the goal it traded places with, so while that switch is on the step find_your_gift is the
-- Index goal and claim_index_reward the gift hunt. The steps stay in the order players get them. `base` is the
-- save's list (GuideRules.listAt): only the variety list trades the two.
function GoalFunnelRules.placeOf(id: string, isOn: (flag: string) -> boolean, base: number): string
	local traded = if base == GuideRules.VARIETY_BASE and isOn(GuideRules.EARLY_FLAG)
		then GuideRules.EARLY_SWAPS[id]
		else nil
	return traded or GoalFunnelRules.SAME_PLACE[id] or id
end

GoalFunnelRules.V2_FUNNEL = "goals_v2"
GoalFunnelRules.V2_STEPS = table.freeze({
	step("first_goal_shown"),
	step("wash_first_cats", "wash1"),
	step("hire_jo", "hireJo"),
	step("open_play_gift", "playGift"),
	step("buy_bubble_shampoo", ShampooGoalRules.BUY_STEP),
	step("use_bubble_shampoo", ShampooGoalRules.STEP),
	step("buy_bubble_soap", "sponge2"),
	step("build_second_tub", "secondTub"),
	step("claim_check_in_gift", "checkin"),
	step("claim_index_reward", "indexClaim"),
	step("open_a_crate", "crate1"),
	step("give_jo_a_pet", "petJo"),
	step("visit_market", "visitStall"),
	step("build_waiting_chairs", "seats1"),
	step("build_wood_counter", "counter1"),
	step("open_more_crates", "crates3"),
	step("find_your_gift", "findGift"),
	step("level_up_jo", "joLevel2"),
	step("reach_spa_level_2", "spaTier2"),
	step("open_cat_hotel", "hotel"),
	step("build_third_tub", "thirdTub"),
	step("hire_sam", "hireSam"),
	step("wash_more_cats", "wash20"),
	step("upgrade_counter", "counter2"),
	step("upgrade_seats", "seats2"),
	step("reach_spa_level_3", "spaTier3"),
	step("build_fourth_tub", "fourthTub"),
	step("start_garden", "garden"),
}) :: { Step }

-- (issue 4612) Without the Garden too: the Build window does not have it where the hotel wing stands
-- (BuildRules.wingParks), so no player gets that goal, and a step for it would count players who never built one.
GoalFunnelRules.V3_FUNNEL = "goals_v3"
do
	local list: { Step } = {}
	for _, which in GoalFunnelRules.V2_STEPS do
		if which.goal ~= CrateGoalRules.STEP and which.goal ~= "garden" then
			table.insert(list, which)
		end
	end
	GoalFunnelRules.V3_STEPS = table.freeze(list) :: { Step }
end

GoalFunnelRules.V4_FUNNEL = "goals_v4"
GoalFunnelRules.V4_STEPS = table.freeze({
	step("first_goal_shown"),
	step("wash_first_cats", "wash1"),
	step("hire_jo", "hireJo"),
	step("use_bubble_shampoo", ShampooGoalRules.USE_STEP),
	step("build_second_tub", "secondTub"),
	step("claim_daily_gift", "checkin"),
	step("open_a_crate", "crate1"),
	step("give_jo_a_pet", "petJo"),
	step("visit_market", "visitStall"),
	step("reach_spa_level_2", "spaTier2"),
	step("open_cat_hotel", "hotel"),
}) :: { Step }

-- The funnels that count a finished goal, and the ones a save must not have begun to be in each.
local FINISHED: { [string]: { string } } = table.freeze({
	[GoalFunnelRules.V3_FUNNEL] = {
		GoalFunnelRules.FUNNEL,
		GoalFunnelRules.V2_FUNNEL,
		GoalFunnelRules.V4_FUNNEL,
	},
	[GoalFunnelRules.V4_FUNNEL] = {
		GoalFunnelRules.FUNNEL,
		GoalFunnelRules.V2_FUNNEL,
		GoalFunnelRules.V3_FUNNEL,
	},
}) :: any

-- The funnel in play under the switches `isOn`: its name and its steps.
function GoalFunnelRules.plan(isOn: (flag: string) -> boolean): (string, { Step })
	if GuideRules.tenOn(isOn) then
		return GoalFunnelRules.V4_FUNNEL, GoalFunnelRules.V4_STEPS
	end
	if isOn(GuideRules.VARIETY_FLAG) and ShampooGoalRules.early(isOn) then
		if isOn(CrateGoalRules.GONE_FLAG) then
			return GoalFunnelRules.V3_FUNNEL, GoalFunnelRules.V3_STEPS
		end
		return GoalFunnelRules.V2_FUNNEL, GoalFunnelRules.V2_STEPS
	end
	return GoalFunnelRules.FUNNEL, GoalFunnelRules.STEPS
end

-- The save's funnel key of step `index` (Telemetry.funnelStep marks the same key), of goals_v1 with no `funnel`.
function GoalFunnelRules.key(index: number, funnel: string?): string
	return `{funnel or GoalFunnelRules.FUNNEL}:{index}`
end

-- (questTen) A save moved to TEN: goals_v3's last step is marked as sent, though it never is. A server from before the
-- switch reads the save's place as past its own list, and would send every step left of that funnel as done.
function GoalFunnelRules.closeV3(logged: { [string]: boolean })
	logged[GoalFunnelRules.key(#GoalFunnelRules.V3_STEPS, GoalFunnelRules.V3_FUNNEL)] = true
end

-- (issue 4612) Whether the save may be in goals_v3 or goals_v4 now, so what it has finished is worth looking up: that funnel runs, the
-- save is not through it, never started an older one, and has started this one or is still on its first goal.
function GoalFunnelRules.follows(
	logged: { [string]: boolean },
	at: number,
	isOn: (flag: string) -> boolean
): boolean
	local funnel, steps = GoalFunnelRules.plan(isOn)
	local others = FINISHED[funnel]
	if others == nil or logged[GoalFunnelRules.key(#steps, funnel)] then
		return false
	end
	for _, other in others do
		if logged[GoalFunnelRules.key(1, other)] then
			return false
		end
	end
	local _, base = GuideRules.listAt(at)
	-- (questTen) a save whose old reward still waits is not on the ten yet
	if funnel == GoalFunnelRules.V4_FUNNEL and base ~= GuideRules.TEN_BASE then
		return false
	end
	return logged[GoalFunnelRules.key(1, funnel)] == true or at == base + 1
end

-- (issue 4612) The place `guide` would be at with every finished goal claimed: past the current goal when it is done, and
-- past each one after it that is done too. `state` and `offered` are what GuideService claims with, `wait` is
-- save.guideWait (what was washed while a goal waited for its Claim). `guide` itself is not changed.
function GoalFunnelRules.finishedAt(
	guide: GuideRules.Guide,
	state: GuideRules.State,
	wait: unknown,
	isOn: (flag: string) -> boolean,
	offered: GuideRules.Offered?
): number
	local ahead: GuideRules.Guide = { at = guide.at, count = guide.count }
	for _ = 1, #GuideRules.VARIETY do
		if GuideRules.claim(ahead, state, isOn, offered) == nil then
			break
		end
		QuestClaimRules.start(wait, ahead, isOn, offered)
	end
	return ahead.at
end

-- The steps to send now, in order. `logged` is save.funnel, `at` the save's place in its goals (save.guide.at) and
-- `shown` whether the goal card is up (Suds is home). `finished` is the place with every finished goal claimed
-- (finishedAt), for goals_v3 and goals_v4; the older funnels do not look at it. Only a save still on its first goal starts the funnel: one from
-- before the switch went on, further along, stays out and never looks like a new player.
function GoalFunnelRules.due(
	logged: { [string]: boolean },
	at: number,
	shown: boolean,
	isOn: (flag: string) -> boolean,
	finished: number?
): { number }
	local funnel, steps = GoalFunnelRules.plan(isOn)
	local newest = FINISHED[funnel] ~= nil
	if newest and not GoalFunnelRules.follows(logged, at, isOn) then
		return {}
	end
	local count = #steps
	if logged[GoalFunnelRules.key(count, funnel)] or not GuideRules.onPath(at) then
		return {} -- finished, or on the old list from before the spa tiers, which has other goals
	end
	local list, base = GuideRules.listNow(at, isOn)
	local place = at - base
	local due: { number } = {}
	if not logged[GoalFunnelRules.key(1, funnel)] then
		if place ~= 1 or not shown then
			return {}
		end
		table.insert(due, 1)
	end
	if newest and finished ~= nil then
		place = math.max(place, finished - base)
	end
	-- each goal of the save's own list: true once the save is past it
	local passed: { [string]: boolean } = {}
	for index = 1, #list do
		local goal = GuideRules.stepNow(base + index, isOn)
		if goal then
			-- goals_v2 and later name the goals themselves; goals_v1 the places a switch swaps goals into
			local id = if funnel == GoalFunnelRules.FUNNEL
				then GoalFunnelRules.placeOf(goal.id, isOn, base)
				else goal.id
			passed[id] = index < place
		end
	end
	local waiting: { number } = {} -- goals this list does not have, sent with the next goal done
	for index = 2, count do
		local which = steps[index]
		local done: boolean? = if which.goal then passed[which.goal] else nil
		if done == nil and which.also then
			done = passed[which.also]
		end
		if done == false then
			break
		end
		if not logged[GoalFunnelRules.key(index, funnel)] then
			table.insert(waiting, index)
		end
		if done then
			table.move(waiting, 1, #waiting, #due + 1, due)
			waiting = {}
		end
	end
	return due
end

return table.freeze(GoalFunnelRules)
