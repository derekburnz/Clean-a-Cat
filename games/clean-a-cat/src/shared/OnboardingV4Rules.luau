--!strict
-- OnboardingV4Rules (switch onboardingV4, issue 4601; Derek, 2026-12-25: "revamp our onboarding so it has more details
-- after the first recap closed and moving forward ... The first 25 are pretty good though"): the funnel onboarding_v4,
-- in onboarding_v3's place while the switch is on (Roblox takes ten funnels a game). FunnelService sends it.
--
-- Steps 1 to 25 are onboarding_v3's own, name for name and with its rules (TelemetryRules.v3Due). onboarding_v3 went from
-- first_recap_closed straight to helper_hired; here come the first quest's pay, the Helpers window, the Hire tap, the
-- hire, the second cat's wash step by step, then each Main Quest in the order players get them with the steps inside.
--
-- After step 25 a step is one of two kinds:
--   goal    a Main Quest done (GuideRules), or the second cat paid for. Never filled in: a player who skips it and does
--           later ones waits there, and the later ones go out with it once it is done. So helper_hired is players who
--           hired, not players who did something after it. A quest the player's list does not have, or that the guide
--           passed over (its switch off), counts as done.
--   detail  a step on the way to the next goal (a window opened, a tap, a build started). The goal done fills in the ones
--           before it, so another way there never reads as a drop.
-- Details are remembered in save.funnel (`mark`), or read off the save (`state`, a GuideRules.state name).
-- Only a brand new save starts it, never one that began onboarding_v3, so no player is in both.
-- Pure, so tests/specs/OnboardingV4Rules.spec.luau covers it. A list that live has sent is never edited: a change is
-- onboarding_v5.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))
local TelemetryRules = require(script.Parent:WaitForChild("TelemetryRules"))

local OnboardingV4Rules = {}

OnboardingV4Rules.FLAG = "onboardingV4"
OnboardingV4Rules.FUNNEL = "onboarding_v4"
OnboardingV4Rules.OPENING = TelemetryRules.V3_TUTORIAL -- 25, first_recap_closed: the last step shared with onboarding_v3

type IsOn = (flag: string) -> boolean

export type Step = {
	name: string,
	goal: string?, -- a goal: the GuideRules step id that is done at it
	must: boolean?, -- a goal that is no quest: its own mark
	state: string?, -- a detail read off the save: a name of GuideRules.state
	paid: string?, -- a detail: this quest's reward is paid (the guide is past it)
}

local function goal(name: string, id: string): Step
	return (table.freeze({ name = name, goal = id }) :: any) :: Step
end
local function mark(name: string): Step
	return (table.freeze({ name = name }) :: any) :: Step
end
local function state(name: string, key: string): Step
	return (table.freeze({ name = name, state = key }) :: any) :: Step
end

OnboardingV4Rules.PATH = table.freeze({
	-- from the first customer's recap to the first helper, where onboarding_v3 lost half
	(table.freeze({ name = "first_quest_paid", paid = "wash1" }) :: any) :: Step, -- 26 "Wash 2 cats" paid: "Hire Jo" shows
	mark("helpers_opened"), -- 27 the Helpers window opened
	mark("hire_tapped"), -- 28 Hire tapped, also when the coins were short
	goal("helper_hired", "hireJo"), -- 29
	-- the second customer's wash
	mark("cat2_taken"), -- 30
	mark("cat2_in_tub"),
	mark("cat2_mud_off"),
	mark("cat2_foamed"),
	mark("cat2_rinsed"),
	mark("cat2_brushed"),
	mark("cat2_bow"),
	mark("cat2_photo"),
	(table.freeze({ name = "cat2_paid", must = true }) :: any) :: Step, -- 38
	mark("cat2_recap_closed"),
	-- the first play gift, 2 minutes of play
	mark("play_gifts_opened"), -- 40 its window
	goal("play_gift_taken", "playGift"),
	-- Bubble Shampoo: bought, readied, used on a cat
	mark("supplies_opened"),
	goal("shampoo_bought", ShampooGoalRules.BUY_STEP),
	mark("shampoo_readied"),
	goal("shampoo_used", ShampooGoalRules.STEP), -- 45
	-- the third customer's wash, and the first tool
	mark("cat3_taken"),
	mark("cat3_in_tub"),
	mark("cat3_mud_off"),
	mark("cat3_rinsed"),
	mark("cat3_brushed"), -- 50
	mark("cat3_paid"),
	mark("cat3_recap_closed"),
	mark("build_opened"), -- the Build window, the tools in it
	goal("bubble_soap_bought", "sponge2"),
	state("second_tub_started", "secondTubStarted"), -- 55
	goal("second_tub_built", "secondTub"),
	mark("checkin_opened"),
	goal("checkin_claimed", "checkin"),
	mark("index_opened"),
	goal("index_reward", "indexClaim"), -- 60
	mark("crate_got"),
	goal("crate_opened", "crate1"),
	mark("pets_opened"),
	goal("pet_with_helper", "petJo"),
	mark("market_opened"), -- 65
	goal("market_done", "visitStall"),
	state("waiting_chairs_started", "seats1Started"),
	goal("waiting_chairs_built", "seats1"),
	state("wood_counter_started", "counter1Started"),
	goal("wood_counter_built", "counter1"), -- 70
	goal("gift_found", "findGift"),
	goal("jo_level_2", "joLevel2"),
	state("spa_tier_2_started", "spaTier2Started"),
	goal("spa_tier_2_built", "spaTier2"),
	goal("cat_hotel", "hotel"), -- 75
	state("third_tub_started", "thirdTubStarted"),
	goal("third_tub_built", "thirdTub"),
	goal("sam_hired", "hireSam"),
	goal("wash_more_cats", "wash20"),
	goal("counter_2_built", "counter2"), -- 80
	goal("seats_2_built", "seats2"),
	state("spa_tier_3_started", "spaTier3Started"),
	goal("spa_tier_3_built", "spaTier3"),
	state("fourth_tub_started", "fourthTubStarted"),
	goal("fourth_tub_built", "fourthTub"), -- 85
}) :: { Step }
OnboardingV4Rules.COUNT = OnboardingV4Rules.OPENING + #OnboardingV4Rules.PATH

-- The windows whose opening is a detail (UI.open's names), reported by the client as ReportStep(WINDOW_REPORT, name).
OnboardingV4Rules.WINDOW_REPORT = "path_window"
OnboardingV4Rules.WINDOWS = table.freeze({
	Helpers = "helpers_opened",
	PlayGifts = "play_gifts_opened",
	Supplies = "supplies_opened",
	Build = "build_opened",
	Checkin = "checkin_opened",
	CatIndex = "index_opened",
	IndexTabs = "index_opened", -- (indexTabs) the Index button's window while that switch is on
	Pets = "pets_opened",
	Stall = "market_opened",
}) :: { [string]: string }

-- What the game calls a wash moment (Telemetry.hook, the carry, the client's bars): the end of the cat's step name.
OnboardingV4Rules.WASH_MOMENTS = table.freeze({
	cat_taken = "taken",
	cat_in_tub = "in_tub",
	scrubbed = "mud_off",
	foamed = "foamed",
	rinsed = "rinsed",
	brushed = "brushed",
	bow_tied = "bow",
	photo_taken = "photo",
	recap_closed = "recap_closed",
}) :: { [string]: string }
OnboardingV4Rules.WASHES_MOST = 5 -- hand washes counted, for quit_point's third field

type Logged = { [string]: boolean }

function OnboardingV4Rules.name(step: number): string?
	if step <= OnboardingV4Rules.OPENING then
		local opening = TelemetryRules.ONBOARDING_V3_STEPS[step]
		return if opening then opening.name else nil
	end
	local which = OnboardingV4Rules.PATH[step - OnboardingV4Rules.OPENING]
	return if which then which.name else nil
end

function OnboardingV4Rules.last(logged: Logged): (number, string)
	local step =
		TelemetryRules.lastLogged(logged, OnboardingV4Rules.FUNNEL, OnboardingV4Rules.COUNT)
	return step, OnboardingV4Rules.name(step) or "none"
end

-- Whether a save may start the funnel: `first` is a brand new save, and it never began onboarding_v3.
function OnboardingV4Rules.mayStart(logged: Logged, first: boolean): boolean
	return first and logged[`{TelemetryRules.ONBOARDING_V3}:1`] ~= true
end

local marks: { [string]: boolean } = {}
for _, which in OnboardingV4Rules.PATH do
	if which.goal == nil and which.state == nil and which.paid == nil then
		marks[which.name] = true
	end
end

function OnboardingV4Rules.markKey(name: string): string
	return `{OnboardingV4Rules.FUNNEL}:did_{name}`
end

-- Remembers a detail in `logged` (save.funnel) of a save that is in the funnel. True when it is new.
function OnboardingV4Rules.remember(logged: Logged, name: string): boolean
	if marks[name] == nil or logged[`{OnboardingV4Rules.FUNNEL}:1`] ~= true then
		return false
	end
	return TelemetryRules.markOnce(logged, OnboardingV4Rules.markKey(name))
end

-- The customers' cats this save washed by hand and was paid for, WASHES_MOST at most.
function OnboardingV4Rules.washes(logged: Logged): number
	for count = OnboardingV4Rules.WASHES_MOST, 1, -1 do
		if logged[`{OnboardingV4Rules.FUNNEL}:wash{count}`] then
			return count
		end
	end
	return 0
end

-- A customer's wash was paid: counts it and gives the step it is, or nil for a save that is not in the funnel.
function OnboardingV4Rules.paidWash(logged: Logged): string?
	if logged[`{OnboardingV4Rules.FUNNEL}:1`] ~= true then
		return nil
	end
	local count = OnboardingV4Rules.washes(logged) + 1
	if count > OnboardingV4Rules.WASHES_MOST then
		return nil
	end
	logged[`{OnboardingV4Rules.FUNNEL}:wash{count}`] = true
	return `cat{count}_paid`
end

-- The step a wash moment is for the cat this save is on, or nil. The first customer's cat has its own steps (1 to 25). A
-- device's report counts only for a cat the server saw taken.
function OnboardingV4Rules.washStep(logged: Logged, moment: string, fromClient: boolean): string?
	local ending = OnboardingV4Rules.WASH_MOMENTS[moment]
	local paid = OnboardingV4Rules.washes(logged)
	if ending == nil or paid < 1 then
		return nil
	end
	local cat = if moment == "recap_closed" then paid else paid + 1
	local name = `cat{cat}_{ending}`
	if marks[name] == nil then
		return nil
	end
	if fromClient and logged[OnboardingV4Rules.markKey(`cat{cat}_taken`)] ~= true then
		return nil
	end
	return name
end

-- quit_point's third field: how many customers' cats the player washed by hand before leaving.
function OnboardingV4Rules.washedWord(logged: Logged): string
	local count = OnboardingV4Rules.washes(logged)
	return if count >= OnboardingV4Rules.WASHES_MOST then `washed_{count}_up` else `washed_{count}`
end

-- Where a save is in its Main Quests, for `due`.
export type Quests = {
	listed: { [string]: boolean }, -- the quests of its list
	passed: { [string]: boolean }, -- those the guide is past: paid, or passed over
	current: string?, -- the quest it is on
	reached: boolean, -- the current quest's count is full
}

function OnboardingV4Rules.quests(guide: GuideRules.Guide, isOn: IsOn): Quests
	local out: Quests = { listed = {}, passed = {}, current = nil, reached = false }
	local list, base = GuideRules.listNow(guide.at, isOn)
	local place = guide.at - base
	for index = 1, #list do
		local which = GuideRules.stepNow(base + index, isOn)
		if which then
			-- (questTen) its "Use Bubble Shampoo" is this funnel's shampoo_used
			local id = if which.id == ShampooGoalRules.USE_STEP
				then ShampooGoalRules.STEP
				else which.id
			out.listed[id] = true
			if index < place then
				out.passed[id] = true
			elseif index == place then
				out.current = id
				out.reached = which.counts ~= nil and guide.count >= which.goal
			end
		end
	end
	return out
end

local function holds(
	which: Step,
	logged: Logged,
	quests: Quests,
	facts: { [string]: boolean }
): boolean
	if which.paid then
		return quests.passed[which.paid] == true
	elseif which.state then
		return facts[which.state] == true
	elseif which.goal then
		local id = which.goal
		return facts[id] == true
			or quests.passed[id] == true
			or (quests.current == id and quests.reached)
			or quests.listed[id] ~= true
	end
	return logged[OnboardingV4Rules.markKey(which.name)] == true
end

-- The path's steps to send now for a save at `last` (OPENING or later), in order: every goal done one after another,
-- then the furthest detail on the way to the first goal that is not.
local function pathDue(
	last: number,
	logged: Logged,
	quests: Quests,
	facts: { [string]: boolean }
): number
	local reached = last
	for step = last + 1, OnboardingV4Rules.COUNT do
		local which = OnboardingV4Rules.PATH[step - OnboardingV4Rules.OPENING]
		if holds(which, logged, quests, facts) then
			reached = step
		elseif which.goal ~= nil or which.must then
			break
		end
	end
	return reached
end

-- The step numbers to send now, in order. `opening` is TelemetryRules.v3Facts with joined, `facts` GuideRules.state,
-- `quests` where the save is in its quests (nil while the switches or the guide are not read: the path waits), and
-- `moment` what is happening now, as for TelemetryRules.v3Due.
function OnboardingV4Rules.due(
	logged: Logged,
	opening: { [string]: boolean },
	facts: { [string]: boolean },
	quests: Quests?,
	moment: string?,
	fromClient: boolean?
): { number }
	local last = OnboardingV4Rules.last(logged)
	local reached = last
	if last < OnboardingV4Rules.OPENING then
		local own: { [string]: boolean } = {}
		for step = 1, OnboardingV4Rules.OPENING do
			local name = TelemetryRules.ONBOARDING_V3_STEPS[step].name
			own[name] = opening[name]
		end
		local due = TelemetryRules.v3Due(last, own, moment, fromClient)
		reached = due[#due] or last
		-- the recap card's report was lost, but the next cat is taken or a helper hired: it is closed
		if
			reached == OnboardingV4Rules.OPENING - 1
			and (facts.hireJo == true or logged[OnboardingV4Rules.markKey("cat2_taken")] == true)
		then
			reached = OnboardingV4Rules.OPENING
		end
	end
	if reached >= OnboardingV4Rules.OPENING and quests ~= nil then
		reached = pathDue(reached, logged, quests, facts)
	end
	local out: { number } = {}
	for step = last + 1, reached do
		table.insert(out, step)
	end
	return out
end

return table.freeze(OnboardingV4Rules)
