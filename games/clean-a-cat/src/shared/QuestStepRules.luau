--!strict
-- QuestStepRules (switch questSteps, issue 5135; Derek, 2026-12-29: "make a new funnel that follows the 10 goals in
-- detail"): the funnel quest_steps_v1, once per new save, beside goals_v4. goals_v4 says at which of the ten Main Quests
-- (GuideRules.TEN) players stop; this one says where inside it. QuestStepService sends it.
--
-- A step is one of two kinds, as in OnboardingV4Rules:
--   goal    a quest finished, paid or not. Never filled in by a later one.
--   detail  on the way to the next goal. The furthest one reached fills in those before it, and the goal fills in all.
-- A detail counts only while its quest is the one on the card: the Build window opened two quests ago says nothing about
-- this one. On a quest with a coins step the window counts only once the coins were there, so "short of coins" and "did
-- not find the menu" stay apart.
-- Pure, so tests/specs/QuestStepRules.spec.luau covers it. A list that live has sent is never edited: a change is
-- quest_steps_v2.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local TelemetryRules = require(script.Parent:WaitForChild("TelemetryRules"))

local QuestStepRules = {}

QuestStepRules.FLAG = "questSteps"
QuestStepRules.FUNNEL = "quest_steps_v1"
QuestStepRules.REPORT = "quest_window" -- ReportStep(REPORT, quest id): that quest's window is open on the device

export type Step = {
	name: string,
	quest: number, -- the place among the ten; one past them for the final scene
	kind: string, -- "shown", "coins", "window", "mark" or "goal"
}

local function step(quest: number, kind: string, name: string): Step
	return (table.freeze({ name = name, quest = quest, kind = kind }) :: any) :: Step
end

QuestStepRules.STEPS = table.freeze({
	step(1, "shown", "first_quest_shown"), -- 1
	step(1, "mark", "q1_cat_taken"),
	step(1, "mark", "q1_cat_in_tub"),
	step(1, "mark", "q1_mud_off"),
	step(1, "mark", "q1_foamed"), -- 5
	step(1, "mark", "q1_rinsed"),
	step(1, "mark", "q1_brushed"),
	step(1, "mark", "q1_bow"),
	step(1, "mark", "q1_photo"),
	step(1, "goal", "q1_done_wash_2_cats"), -- 10
	step(2, "shown", "q2_shown"),
	step(2, "window", "q2_helpers_opened"),
	step(2, "mark", "q2_hire_tapped"), -- also with too few coins
	step(2, "goal", "q2_done_hire_jo"),
	step(3, "shown", "q3_shown"), -- 15
	step(3, "window", "q3_supplies_opened"),
	step(3, "mark", "q3_has_shampoo"), -- bought, or got as a gift
	step(3, "goal", "q3_done_use_shampoo"),
	step(4, "shown", "q4_shown"),
	step(4, "coins", "q4_enough_coins"), -- 20
	step(4, "window", "q4_build_opened"),
	step(4, "goal", "q4_done_second_tub"),
	step(5, "shown", "q5_shown"),
	step(5, "window", "q5_daily_opened"),
	step(5, "goal", "q5_done_daily_gift"), -- 25
	step(6, "shown", "q6_shown"),
	step(6, "window", "q6_crates_opened"), -- the crate window, not yet a crate
	step(6, "goal", "q6_done_open_a_crate"),
	step(7, "shown", "q7_shown"),
	step(7, "window", "q7_pets_opened"), -- 30
	step(7, "goal", "q7_done_give_jo_a_pet"),
	step(8, "shown", "q8_shown"),
	step(8, "mark", "q8_out_in_town"), -- far from their own spa
	step(8, "mark", "q8_at_the_market"),
	step(8, "window", "q8_market_opened"), -- 35
	step(8, "goal", "q8_done_market_gift"),
	step(9, "shown", "q9_shown"),
	step(9, "coins", "q9_enough_coins"),
	step(9, "window", "q9_build_opened"),
	step(9, "goal", "q9_done_spa_level_2"), -- 40
	step(10, "shown", "q10_shown"),
	step(10, "coins", "q10_enough_coins"),
	step(10, "window", "q10_build_opened"),
	step(10, "goal", "q10_done_cat_hotel"),
	step(11, "mark", "final_scene_seen"), -- 45 "Create the best Spa!" (questFinale)
}) :: { Step }

-- The windows each quest is done in (UI.open's names), by the quest's id. wash1 has none. A crate opens from CrateShelf,
-- the Pets window's crates row (crateShelf), or from Crate, the older window that its odds button still opens.
QuestStepRules.WINDOWS = table.freeze({
	hireJo = { "Helpers" },
	shampooUse = { "Supplies" },
	secondTub = { "Build" },
	checkin = { "Checkin" },
	crate1 = { "CrateShelf", "Crate" },
	petJo = { "Pets" },
	visitStall = { "Stall" },
	spaTier2 = { "Build" },
	hotel = { "Build" },
}) :: { [string]: { string } }

-- What the game calls a wash moment (FunnelService's momentV3): its step.
QuestStepRules.WASH = table.freeze({
	cat_taken = "q1_cat_taken",
	cat_in_tub = "q1_cat_in_tub",
	scrubbed = "q1_mud_off",
	foamed = "q1_foamed",
	rinsed = "q1_rinsed",
	brushed = "q1_brushed",
	bow_tied = "q1_bow",
	photo_taken = "q1_photo",
}) :: { [string]: string }

type Logged = { [string]: boolean }

function QuestStepRules.key(index: number): string
	return `{QuestStepRules.FUNNEL}:{index}`
end

local function markKey(name: string): string
	return `{QuestStepRules.FUNNEL}:did_{name}`
end

-- The quest the save stands on, 1 to 10, one past them at the end; nil when it is not on the ten.
function QuestStepRules.place(at: number): number?
	local _, base = GuideRules.listAt(at)
	return if base == GuideRules.TEN_BASE then math.min(at - base, #GuideRules.TEN + 1) else nil
end

-- Whether `coins` pay for the build of the quest at `place`; true for a quest that is no build. The server and the
-- device both ask, so the device reports a Build window the server will take.
function QuestStepRules.enough(
	place: number,
	coins: number,
	isOn: (flag: string) -> boolean
): boolean
	local quest: GuideRules.Step? = GuideRules.TEN[place]
	if quest == nil or quest.build == nil then
		return true
	end
	local item = BuildRules.item(quest.build, isOn)
	return item ~= nil and coins >= (item.price or 0)
end

-- Whether the save is in the funnel now and not through it. Only one on its first quest, with the card up (`shown`),
-- starts it, and never one that moved over from the list before the ten.
function QuestStepRules.follows(logged: Logged, at: number, shown: boolean): boolean
	local place = QuestStepRules.place(at)
	if place == nil or logged[QuestStepRules.key(#QuestStepRules.STEPS)] then
		return false
	end
	if logged[QuestStepRules.key(1)] then
		return true
	end
	return place == 1
		and shown
		and not (logged["goals_v1:1"] or logged["goals_v2:1"] or logged["goals_v3:1"])
end

-- Remembers a detail of the quest at `place` in `logged` (save.funnel) of a save in the funnel. A name of another quest, or
-- a window before its coins, is not taken.
function QuestStepRules.remember(logged: Logged, place: number, name: string)
	if not logged[QuestStepRules.key(1)] then
		return
	end
	local coins: string? = nil
	for _, which in QuestStepRules.STEPS do
		if which.quest == place then
			if which.kind == "coins" then
				coins = which.name
			elseif which.name == name then
				if which.kind ~= "window" or coins == nil or logged[markKey(coins)] then
					logged[markKey(name)] = true
				end
				return
			end
		end
	end
end

-- The same for the step of that kind ("coins", "window") of the quest at `place`.
function QuestStepRules.rememberKind(logged: Logged, place: number, kind: string)
	for _, which in QuestStepRules.STEPS do
		if which.quest == place and which.kind == kind then
			if kind == "coins" then
				logged[markKey(which.name)] = true
			else
				QuestStepRules.remember(logged, place, which.name)
			end
		end
	end
end

-- The step numbers to send now, in order, for a save that `follows`. `place` is the quest on the card and `finished` the
-- one it would be on with every finished quest paid (GoalFunnelRules.finishedAt).
function QuestStepRules.due(logged: Logged, place: number, finished: number): { number }
	local last = TelemetryRules.lastLogged(logged, QuestStepRules.FUNNEL, #QuestStepRules.STEPS)
	local reached = last
	for index = last + 1, #QuestStepRules.STEPS do
		local which = QuestStepRules.STEPS[index]
		local holds: boolean
		if which.kind == "goal" then
			holds = finished > which.quest
			if not holds then
				break
			end
		elseif which.kind == "shown" then
			holds = place >= which.quest
		else
			holds = logged[markKey(which.name)] == true
		end
		if holds then
			reached = index
		end
	end
	local out: { number } = {}
	for index = last + 1, reached do
		table.insert(out, index)
	end
	return out
end

return table.freeze(QuestStepRules)
