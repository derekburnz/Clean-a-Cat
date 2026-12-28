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
local CrateGoalRules = require(script.Parent:WaitForChild("CrateGoalRules"))
local FirstLoudRules = require(script.Parent:WaitForChild("FirstLoudRules"))
local GoalVarietyRules = require(script.Parent:WaitForChild("GoalVarietyRules"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))
local TownStallRules = require(script.Parent:WaitForChild("TownStallRules"))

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
	-- (issue 2305) the BuildRules id a build step asks for: the step is skipped where that build is not offered (a
	-- switch took it out, or the hotel wing parks the Garden on the big plots), and its state is read from the save
	build: string?,
	built: boolean?, -- true: done once the build is finished (stations); else once it is started or built
	holds: string?, -- the State entry a state step reads when it is not its own id
}

-- Where a save is in the guide.
export type Guide = {
	at: number, -- the current step: 1 to #STEPS, then #STEPS + k for the k-th "Wash N cats"
	count: number, -- the current counting step's count
}

-- What one wash adds: "wash" a cat washed by hand, "any" a cat washed by hand or by a helper, "bow" a bow put on,
-- "dirty" a cat at dirt level 3 or 4 washed by hand, "special" a special visitor's cat washed by hand, "shampoo" a
-- cat washed by hand with a Bubble Shampoo use spent on it (shampooGoal).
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
	-- (goalPath) read by the path's own state steps; a save has them all, a test may leave them out
	expansionUnlocked: boolean?,
	checkin: { lastDay: number?, days: number? }?,
	playGifts: { got: number? }?,
	-- (goalVariety) what the player did for the variety goals (GoalVarietyRules.clean); a save may leave it out
	goalMore: unknown?,
	marketFree: unknown?, -- (marketFree) the Market's free first item is taken
	-- (questTen) whether Bubble Shampoo was used (ShampooGoalRules.used); a test may leave them out
	supplies: { [string]: number }?,
	supplyReady: unknown?,
	shampooFirst: unknown?,
}

type IsOn = (flag: string) -> boolean
-- (issue 2305) whether BuildRules id `id` is offered now (BuildRules.offered); nil reads every build as offered
export type Offered = (id: string) -> boolean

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

-- (issue 2305) `which` as a build step for BuildRules id `id`, done once it is built when `built`, else once started.
-- `holds`: the State entry it reads when that is not its own id.
local function build(which: Step, id: string, built: boolean, holds: string?): Step
	local copy = table.clone(which :: any)
	copy.build = id
	copy.built = built
	copy.holds = holds
	return (table.freeze(copy) :: any) :: Step
end

-- (issue 2305) A build step whose next goal needs it is done when the build is finished, not started: "Start Spa
-- Tier 2" was done the moment it started, and "Start the Third Tub" then sat over a row still locked behind the tier
-- for its 5 minutes (one builder, and the Third Tub opens at tier 2). The same for the Third Tub before the Cat
-- Hotel, the tier 3 pieces before Spa Tier 3, and Spa Tier 3 and the Fourth Tub before the Garden. Shared by both
-- lists, so a step means the same on either.
local SECOND_TUB = build(
	step("secondTub", "Build the Second Tub", 1, 30, "Build", nil, "builds", "tubBuilds"),
	"SecondTub",
	true
)
local THIRD_TUB = build(
	step("thirdTub", "Build the Third Tub", 1, 100, "Build", nil, "builds", "tubBuilds"),
	"ThirdTub",
	true
)
local FOURTH_TUB = build(
	step("fourthTub", "Build the Fourth Tub", 1, 300, "Build", nil, "builds", "tubBuilds"),
	"FourthTub",
	true
)
local GARDEN = build(
	step("garden", "Start the Garden", 1, 500, "Build", nil, "builds", "tubBuilds", "dirtLevels"),
	"Garden",
	false
)

local HOTEL = build(
	step("hotel", "Open the Cat Hotel", 1, 200, "Hotel", nil, "builds", "catHotel", "expansionDoor"),
	"CatHotel",
	false
)

GuideRules.STEPS = table.freeze({
	step("wash3", "Wash 3 cats", 3, 20, "Sponge", "wash"),
	step("hireJo", "Hire Jo", 1, 25, "Helper", nil, "workers"),
	-- Design's "Upgrade your Sponge": the sponge's one upgrade is the Bubble Soap tool (ToolRules.TOOLS), so the line
	-- and the picture are the Tools board's own (Design-Agent, 2026-12-03)
	step("sponge2", "Buy Bubble Soap", 1, 20, "ShopToolBubbleSoap", nil, "toolsBoard"),
	SECOND_TUB,
	step("wash10", "Wash 10 cats", 10, 40, "Sponge", "wash"),
	step("bows3", "Put a bow on 3 cats", 3, 30, "Bow", "bow", "bowTiers"),
	step("dirty1", "Wash a dirty cat", 1, 40, "Mud", "dirty", "dirtLevels"),
	step("crate1", "Open a crate", 1, 50, "Crate", nil, "pets"),
	step("petJo", "Give Jo a pet", 1, 40, "QuestJoPet", nil, "pets", "workers"),
	step("joLevel2", "Level up Jo", 1, 60, "Helper", nil, "workers"),
	THIRD_TUB,
	step("special1", "Wash a special visitor's cat", 1, 100, "Star", "special", "specialVisitors"),
	step("hireSam", "Hire Sam", 1, 150, "Helper", nil, "workers"),
	step("indexClaim", "Claim a Cat Index reward", 1, 100, "Index", nil, "indexMilestones"),
	step("fuse1", "Fuse three pets", 1, 150, "QuestFuse", nil, "pets"),
	step("wash50", "Wash 50 cats", 50, 250, "Sponge", "any"),
	FOURTH_TUB,
	GARDEN,
}) :: { Step }

GuideRules.MORE_FIRST = 100 -- the first "Wash N cats" after the chain
GuideRules.MORE_STEP = 50 -- each one after it asks this many more
GuideRules.MORE_MOST = 500
GuideRules.MORE_PAY = 2 -- coins a cat

-- Switch goalPath (issue 2182, Derek 2026-12-08: "make sure the goals actually follow the milestones that people would
-- hit along the way"). STEPS was written before the spa tiers (spaTiers, issue 1989): the Third Tub, the Cat Hotel,
-- the Fourth Tub and the Garden now wait for a tier up, so STEPS asked for "Start the Third Tub" while the Build
-- window held it dark behind Spa Tier 2. PATH is the same idea in the order a new player meets things today
-- (tuning.md section 11c has the table and the minute each one comes): the first customer's opening gift pays for
-- Jo, the play gift at 2:00 and the check in at 3:45 come before the first special visitor at 4:00, whose crate
-- gives the first pet; then the tier 1 builds that Spa Tier 2 needs, the tier up, the tier 2 builds with the Cat
-- Hotel, and Spa Tier 3 before the Fourth Tub and the Garden. Every bow step went: a bow is now a step of every wash.
-- The goals are already small (guideSmall leaves PATH alone; its "Wash N cats" rounds still follow it).
-- A save on PATH keeps `at` as PATH_BASE + its place, so `at` alone says which list it is on (no new save field,
-- and the client's side panel reads the same attribute); follow moves a save between the lists when the switch moves.
GuideRules.PATH_FLAG = "goalPath"
GuideRules.PATH_BASE = 10000
-- (issue 2305) STEPS predates the spa tiers: with spaTiers on it asks for the Third Tub at goal 11 while the Build
-- window holds it behind Spa Tier 2, a goal that cannot be done. So with spaTiers on the guide is on PATH whatever
-- goalPath says; with both off it is STEPS as before.
GuideRules.TIERS_FLAG = "spaTiers"

-- Whether the guide follows PATH under the switches `isOn`.
function GuideRules.pathOn(isOn: (flag: string) -> boolean): boolean
	return isOn(GuideRules.PATH_FLAG) or isOn(GuideRules.TIERS_FLAG)
end

GuideRules.PATH = table.freeze({
	step("wash1", "Wash a cat", 1, 10, "Sponge", "wash"),
	step("hireJo", "Hire Jo", 1, 25, "Helper", nil, "workers"),
	step("playGift", "Open a play gift", 1, 20, "Gift", nil, "playGifts"),
	step("sponge2", "Buy Bubble Soap", 1, 20, "ShopToolBubbleSoap", nil, "toolsBoard"),
	SECOND_TUB,
	step("checkin", "Claim a check in gift", 1, 20, "Calendar", nil, "checkinCard"),
	step("special1", "Wash a special visitor's cat", 1, 40, "Star", "special", "specialVisitors"),
	step("crate1", "Open a crate", 1, 50, "Crate", nil, "pets"),
	step("petJo", "Give Jo a pet", 1, 40, "QuestJoPet", nil, "pets", "workers"),
	build(
		step(
			"seats1",
			"Build the Waiting Chairs",
			1,
			30,
			"Build",
			nil,
			"builds",
			"buildCatalogue",
			"waitSeats"
		),
		"WaitSeats1",
		true
	),
	build(
		step("counter1", "Build the Wood Counter", 1, 40, "Build", nil, "builds", "buildCatalogue"),
		"Counter1",
		true
	),
	step("wash5", "Wash 5 cats", 5, 25, "Sponge", "wash"),
	step("dirty1", "Wash a dirty cat", 1, 40, "Mud", "dirty", "dirtLevels"),
	step("indexClaim", "Claim a Cat Index reward", 1, 100, "Index", nil, "indexMilestones"),
	step("joLevel2", "Level up Jo", 1, 60, "Helper", nil, "workers"),
	build(
		step(
			"spaTier2",
			"Reach Spa Tier 2",
			1,
			150,
			"Build",
			nil,
			"builds",
			"spaTiers",
			"buildLines"
		),
		"SpaTier2",
		true
	),
	THIRD_TUB,
	HOTEL,
	step("hireSam", "Hire Sam", 1, 150, "Helper", nil, "workers"),
	step("fuse1", "Fuse three pets", 1, 150, "QuestFuse", nil, "pets"),
	step("wash20", "Wash 20 cats", 20, 100, "Sponge", "any"),
	-- (issue 2305) the pieces Spa Tier 3 needs (SpaTierRules.TIERS), so it is never asked while its row still waits for
	-- them. Its Brush Table has no goal: it is in the game only while tubBuilds or dirtLevels is off, and then there
	-- are no tubs and so no tier ups (BuildRules.shown).
	build(
		step("counter2", "Upgrade the Counter", 1, 60, "Build", nil, "builds", "buildCatalogue"),
		"Counter2",
		true
	),
	build(
		step(
			"seats2",
			"Upgrade the Waiting Seats",
			1,
			50,
			"Build",
			nil,
			"builds",
			"buildCatalogue",
			"waitSeats"
		),
		"WaitSeats2",
		true
	),
	build(
		step(
			"spaTier3",
			"Reach Spa Tier 3",
			1,
			500,
			"Build",
			nil,
			"builds",
			"spaTiers",
			"buildLines"
		),
		"SpaTier3",
		true
	),
	FOURTH_TUB,
	GARDEN,
}) :: { Step }

-- (switch toolLevels, issue 2915; docs/design/clean-a-cat/features/reel-progression-check.md) PATH's "more of the
-- same" goal after the Wood Counter opens a new tool level in its place: "Wash 5 cats" becomes "Upgrade the Brush"
-- (the Brush's level 2, the Pro Brush in ToolRules). Swapped in place, so no saved `at` moves; a save already
-- holding the Pro Brush gets the step done at the next settle, or Claim with guideClaim.
GuideRules.LEVELS_FLAG = "toolLevels" -- ToolRules.LEVELS_FLAG
GuideRules.LEVEL_SWAPS = table.freeze({
	wash5 = step(
		"brush2",
		"Upgrade the Brush",
		1,
		25,
		"ShopToolProBrush",
		nil,
		"toolsBoard",
		"toolLevels"
	),
}) :: { [string]: Step }

-- Switch goalVariety (issue 3365, Derek, 2026-12-16: goals "when you think the players might be getting bored of the same
-- repetitive washing and upgrading, probably around 3 min in ... go find a gift ... checkout certain stands ... opening
-- crates"). VARIETY is PATH with the variety goals added: the personal gift right after the check in gift (about 3:45),
-- the town stands between the build goals, and "Open 3 crates" after the dirty cat. A third list, as PATH was: a save on
-- it keeps `at` as VARIETY_BASE + its place, so no saved place moves when the switch goes on or off (follow moves it to
-- the same or next step of the other list). The variety goals are skipped, with no pay, when their switches are off.
GuideRules.VARIETY_FLAG = GoalVarietyRules.FLAG
GuideRules.VARIETY_BASE = 20000
local VARIETY_AFTER: { [string]: { Step } } = {
	checkin = {
		step("findGift", "Find your gift", 1, 40, "Gift", nil, "townRing"),
	},
	petJo = {
		step("visitStall", "Visit the Market", 1, 30, "TownPinStall", nil, "townRing", "townStall"),
	},
	dirty1 = {
		step("crates3", "Open 3 crates", 3, 60, "Crate", "crate", "pets"),
	},
	joLevel2 = {
		step(
			"visitBoards",
			"Visit the Top Players board",
			1,
			30,
			"TownPinLeaderboards",
			nil,
			"townRing",
			"townBoards"
		),
	},
	hotel = {
		step(
			"visitBoard",
			"Visit the What's new board",
			1,
			30,
			"TownPinBoard",
			nil,
			"townRing",
			"streetBoard"
		),
	},
}
do
	local list: { Step } = {}
	for _, which in GuideRules.PATH do
		table.insert(list, which)
		local extra: { Step }? = VARIETY_AFTER[which.id]
		if extra then
			for _, added in extra do
				table.insert(list, added)
			end
		end
	end
	GuideRules.VARIETY = table.freeze(list) :: { Step }
end

-- Switch goalPace (issue 3368; Derek 2026-12-16: "some goals feel reptitive like wash a single dirty cat on the later
-- goals but thats litterally the first tutorial goal", "put that cat hotel like the first goal after getting tier 2",
-- "the jump to washing 20 cats seems a little insane maybe do like 5-10 max and have helpers washes count"). PATH
-- steps swapped in place, so no saved `at` moves: the Cat Hotel and the Third Tub trade places (the hotel comes right
-- after Spa Level 2), "Wash a dirty cat" grows to two muddy cats, "Wash 20 cats" is 10 cats and a helper's wash
-- counts ("any"), and the endless "Wash N cats" rounds go 5, 7, 9, then 10 at most, paying more a cat.
GuideRules.PACE_FLAG = "goalPace"
GuideRules.PACE_SWAPS = table.freeze({
	thirdTub = HOTEL,
	hotel = THIRD_TUB,
	dirty1 = step("dirty1", "Wash 2 muddy cats", 2, 50, "Mud", "dirty", "dirtLevels"),
	wash20 = step("wash20", "Wash 10 cats", 10, 60, "Sponge", "any"),
}) :: { [string]: Step }
GuideRules.PACE_MORE_FIRST = 5
GuideRules.PACE_MORE_STEP = 2
GuideRules.PACE_MORE_MOST = 10
GuideRules.PACE_MORE_PAY = 6 -- coins a cat

-- Switch firstLoud (issue 3684, FirstLoudRules): PATH's and VARIETY's first goal "Wash a cat" is "Wash 4 cats" in
-- place, so no saved `at` moves; GuideService counts Suds' wash as the first of the four, and the card opens at 1 / 4.
GuideRules.LOUD_FLAG = FirstLoudRules.FLAG
GuideRules.LOUD_FIRST = step(
	FirstLoudRules.GOAL_ID,
	`Wash {FirstLoudRules.GOAL} cats`,
	FirstLoudRules.GOAL,
	FirstLoudRules.COINS,
	"Sponge",
	"wash"
)

-- Switch firstTwo (issue 4134, FirstLoudRules; Derek 2026-12-23: "wash 2 cats total (tutorial and 1 after) instead of
-- 4"): that first goal is "Wash 2 cats" in place, with or without firstLoud, for the same pay. A save already on it
-- with 2 or more washed is done at the next check.
GuideRules.TWO_FLAG = FirstLoudRules.TWO_FLAG
GuideRules.TWO_FIRST = step(
	FirstLoudRules.GOAL_ID,
	`Wash {FirstLoudRules.TWO_GOAL} cats`,
	FirstLoudRules.TWO_GOAL,
	FirstLoudRules.COINS,
	"Sponge",
	"wash"
)

-- Switch crateGoal (CrateGoalRules; Derek 2026-12-22: "for open 3 crates make it 1 crate"): VARIETY's crate goal asks
-- for one crate in place, so no saved `at` moves; a count already past it is done at the next check.
GuideRules.CRATE_FLAG = CrateGoalRules.FLAG
GuideRules.CRATE_ONE = step(CrateGoalRules.STEP, "Open 1 crate", 1, 60, "Crate", "crate", "pets")

-- Switch marketFree (issue 4172, TownStallRules; Derek 2026-12-23: "for the go to market goal add a get item from
-- market (make first item a scripted free one)"): VARIETY's Market goal reads "Get a free Market item" in place, so
-- no saved `at` moves, and is done by taking the Market's free first item (GoalVarietyRules.state), not by arriving.
-- stepNow swaps it; the id, pay and picture stay, so Go still leads to the Market.
GuideRules.MARKET_FREE = step(
	GoalVarietyRules.MARKET_STEP,
	"Get a free Market item",
	1,
	30,
	"TownPinStall",
	nil,
	"townRing",
	"townStall"
)

-- `which` as the switches `isOn` word it: the Market goal's free item wording (marketFree), else itself. (questTen) TEN
-- has its own words for it.
function GuideRules.marketed(which: Step?, isOn: (flag: string) -> boolean): Step?
	if
		which ~= nil
		and which.id == GoalVarietyRules.MARKET_STEP
		and not table.find(GuideRules.TEN, which)
		and TownStallRules.freeOn(isOn)
	then
		return GuideRules.MARKET_FREE
	end
	return which
end

-- Switch shampooGoal (issue 4167, ShampooGoalRules; Derek 2026-12-23: an early goal should be "buying like the bubble
-- shampoo then using it so they know that part of the game"): PATH's and VARIETY's "Wash 5 cats", which toolLevels
-- turns into "Upgrade the Brush", is "Use Bubble Shampoo on a cat" in place, so no saved `at` moves. It counts only a
-- hand wash that spent a use (the fact ShampooGoalRules.FACT). It needs spaSupplies (ShampooGoalRules.on): with the
-- supplies off the old goal stays. A save sitting on "Wash 5 cats" with a count (toolLevels off) would be done as the
-- switch goes on; with toolLevels on the place holds a goal with no count.
GuideRules.SHAMPOO_FLAG = ShampooGoalRules.FLAG
GuideRules.SHAMPOO_STEP = step(
	ShampooGoalRules.STEP,
	ShampooGoalRules.TEXT,
	1,
	ShampooGoalRules.COINS,
	ShampooGoalRules.PICTURE,
	ShampooGoalRules.FACT,
	"spaSupplies"
)

-- Switch indexEarly (issue 4182, IndexMilestones.EARLY_FLAG; Derek 2026-12-23: "put index rewards to claim much
-- earlier along track so people do them"): on VARIETY "Claim a Cat Index reward" and "Find your gift" trade places, so
-- the Index goal comes right after the check in gift (place 7, it was 17) and the gift hunt where the Index goal
-- was. Swapped in place, so no saved `at` moves. The same switch gives the Index a first reward every player has by
-- then (IndexMilestones.EARLY_TOTAL), so the goal always has something to claim. PATH has no gift hunt and stays.
GuideRules.EARLY_FLAG = "indexEarly"
GuideRules.EARLY_SWAPS = table.freeze({
	findGift = "indexClaim",
	indexClaim = "findGift",
}) :: { [string]: string }
local EARLY_STEPS: { [string]: Step } = {}
for _, which in GuideRules.VARIETY do
	if GuideRules.EARLY_SWAPS[which.id] then
		EARLY_STEPS[which.id] = which
	end
end

-- Switch shampooEarly (issue 4293, ShampooGoalRules.early): VARIETY in another order. "Buy Bubble Shampoo" and "Use
-- Bubble Shampoo on a cat" come right after the play gift, ahead of the first builds; the buy goal takes the room of
-- the visitor goal, which is off the track, so the list is as long as before and only the goals from "Buy Bubble
-- Soap" to "Build the Wood Counter" stand one or two places later. A save in that stretch as the switch goes on sees
-- at most the last two goals it did again, done already; one past it is not touched.
GuideRules.BUY_STEP = step(
	ShampooGoalRules.BUY_STEP,
	ShampooGoalRules.BUY_TEXT,
	1,
	ShampooGoalRules.BUY_COINS,
	ShampooGoalRules.PICTURE,
	ShampooGoalRules.BUY_FACT,
	"spaSupplies"
)
GuideRules.EARLY_AFTER = "playGift"
do
	local use: Step? = nil
	for _, which in GuideRules.VARIETY do
		if which.id == ShampooGoalRules.IN_PLACE_OF then
			use = which
		end
	end
	local list: { Step } = {}
	for _, which in GuideRules.VARIETY do
		if which.id ~= ShampooGoalRules.IN_PLACE_OF and which.id ~= "special1" then
			table.insert(list, which)
		end
		if which.id == GuideRules.EARLY_AFTER then
			table.insert(list, GuideRules.BUY_STEP)
			table.insert(list, use :: Step)
		end
	end
	GuideRules.EARLY_LIST = table.freeze(list) :: { Step }
end

-- Switch questTen (issue 4759; docs/design/clean-a-cat/features/main-quest-ten.md; Derek 2026-12-27: "keep the main
-- quest less long (ideally around 10 steps ... more focused on teaching them the actual game instead of repetitive
-- quests"). TEN is a list of its own at TEN_BASE, so an old save's place still reads right and no save field is new. No
-- other goal switch swaps, words or removes a step of it, and nothing comes after the last one (endsOn). follow moves a
-- save on it and off it. Every line is at most 18 letters, so the card can have one size (issue 4760).
GuideRules.TEN_FLAG = "questTen"
GuideRules.TEN_BASE = 30000
GuideRules.TEN = table.freeze({
	step("wash1", "Wash 2 cats", 2, 25, "QuestWash", "wash"), -- Suds is the first (GuideService's head start)
	step("hireJo", "Hire Jo", 1, 60, "StaffJo", nil, "workers"),
	step(
		ShampooGoalRules.USE_STEP,
		"Use Bubble Shampoo",
		1,
		50,
		ShampooGoalRules.PICTURE,
		nil,
		"spaSupplies"
	),
	build(
		step(
			"secondTub",
			"Build a Second Tub",
			1,
			30,
			"ShopBuildSecondTub",
			nil,
			"builds",
			"tubBuilds"
		),
		"SecondTub",
		true
	),
	step("checkin", "Claim a Daily gift", 1, 50, "Calendar", nil, "checkinCard"),
	step("crate1", "Open a crate", 1, 50, "Crate", nil, "pets"),
	step("petJo", "Give Jo a pet", 1, 60, "QuestJoPet", nil, "pets", "workers"),
	-- the free first item (TownStallRules.freeOn); without it there is no gift to get
	step(
		GoalVarietyRules.MARKET_STEP,
		"Get a Market gift",
		1,
		100,
		"TownPinStall",
		nil,
		"townRing",
		"townStall",
		"marketFree",
		"stallStock",
		"spaSupplies"
	),
	build(
		step(
			"spaTier2",
			"Reach Spa Level 2",
			1,
			200,
			"ShopBuildSpaTier2",
			nil,
			"builds",
			"spaTiers",
			"buildLines"
		),
		"SpaTier2",
		true
	),
	build(
		step(
			"hotel",
			"Open the Cat Hotel",
			1,
			200,
			"Hotel",
			nil,
			"builds",
			"catHotel",
			"expansionDoor"
		),
		"CatHotel",
		true,
		"hotelBuilt" -- "hotel" is true from the start of the build on, for the other lists
	),
}) :: { Step }
-- The other lists' id of a TEN step, where it is not the same one
local TEN_OLD_ID: { [string]: string } = table.freeze({
	[ShampooGoalRules.USE_STEP] = ShampooGoalRules.STEP,
}) :: any

-- Whether the guide follows TEN under the switches `isOn`.
function GuideRules.tenOn(isOn: (flag: string) -> boolean): boolean
	return isOn(GuideRules.TEN_FLAG) and GuideRules.pathOn(isOn)
end

-- Switch goalEnd (issue 3734; Derek 2026-12-21: "just remove next goal after all tutorial goals are done no need to
-- reptitively show wash 9 cats and an arrow its annoying"). Past its fixed list the guide has nothing left: the endless
-- "Wash N cats" step (MORE_ID) never counts, so it never pays or toasts, and GuideViewRules gives the card no line.
GuideRules.END_FLAG = "goalEnd"
GuideRules.MORE_ID = "washMore"

-- Whether nothing comes after the fixed list: goalEnd, or (questTen) the ten.
function GuideRules.endsOn(isOn: (flag: string) -> boolean): boolean
	return isOn(GuideRules.END_FLAG) or GuideRules.tenOn(isOn)
end

-- Whether `which` is the endless step that endsOn ends, under the switches `isOn`.
function GuideRules.ended(which: Step?, isOn: (flag: string) -> boolean): boolean
	return which ~= nil and which.id == GuideRules.MORE_ID and GuideRules.endsOn(isOn)
end

-- Switch dirtyGoal (issue 3369): "Wash a dirty cat" counts a dirt level 3 or 4 cat washed by hand, which a common cat
-- is only now and then, so the goal sat for many washes. While it is current the server makes sure a muddy cat is
-- in the line (SpaService.newOrder). The step's id is DIRTY_STEP.
GuideRules.MUD_FLAG = "dirtyGoal"
GuideRules.DIRTY_STEP = "dirty1"

-- Switch goalLevelWord (issue 3370; Derek 2026-12-16: "it says tier 2 some places and level 2 some other places"): the
-- goals say "Reach Spa Level 2", the word the Build window uses with tierClear.
GuideRules.WORD_FLAG = "goalLevelWord"

-- The longest list, for the loops that walk past skipped steps.
local LONGEST = math.max(#GuideRules.STEPS, #GuideRules.PATH, #GuideRules.VARIETY, #GuideRules.TEN)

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
			build = usual.build,
			built = usual.built,
		}) :: any) :: Step
		else usual
end
table.freeze(SMALL_STEPS)

local MAX_AT = 1e6 -- a damaged save's `at` is held under this

-- A list's base from what a caller passes: true is PATH (goalPath), false or nil STEPS, a number is the base itself.
local function baseOf(which: boolean | number | nil): number
	if type(which) == "number" then
		return which
	end
	return if which then GuideRules.PATH_BASE else 0
end

-- Which list the switches `isOn` put a guide on: its base (0 STEPS, PATH_BASE, VARIETY_BASE with goalVariety, or
-- TEN_BASE with questTen).
function GuideRules.baseFor(isOn: (flag: string) -> boolean): number
	if GuideRules.tenOn(isOn) then
		return GuideRules.TEN_BASE
	end
	if GuideRules.pathOn(isOn) and isOn(GuideRules.VARIETY_FLAG) then
		return GuideRules.VARIETY_BASE
	end
	return if GuideRules.pathOn(isOn) then GuideRules.PATH_BASE else 0
end

-- A new guide at the first step; on PATH when `path` (switch goalPath) is on, or on the list with that base.
function GuideRules.new(path: (boolean | number)?): Guide
	return { at = baseOf(path) + 1, count = 0 }
end

-- Whether `at` is a place on PATH, VARIETY or TEN, not on STEPS.
function GuideRules.onPath(at: number): boolean
	return at > GuideRules.PATH_BASE
end

-- The list `at` is a place on, and that list's base.
function GuideRules.listAt(at: number): ({ Step }, number)
	if at > GuideRules.TEN_BASE then
		return GuideRules.TEN, GuideRules.TEN_BASE
	end
	if at > GuideRules.VARIETY_BASE then
		return GuideRules.VARIETY, GuideRules.VARIETY_BASE
	elseif at > GuideRules.PATH_BASE then
		return GuideRules.PATH, GuideRules.PATH_BASE
	end
	return GuideRules.STEPS, 0
end

-- The list `at` is a place on as the switches `isOn` order it: (shampooEarly) EARLY_LIST for VARIETY.
function GuideRules.listNow(at: number, isOn: (flag: string) -> boolean): ({ Step }, number)
	local list, base = GuideRules.listAt(at)
	if base == GuideRules.VARIETY_BASE and ShampooGoalRules.early(isOn) then
		list = GuideRules.EARLY_LIST
	end
	return list, base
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
function GuideRules.moreGoal(k: number, small: boolean?, pace: boolean?): number
	local round = math.max(k, 1) - 1
	if pace then
		return math.min(
			GuideRules.PACE_MORE_FIRST + GuideRules.PACE_MORE_STEP * round,
			GuideRules.PACE_MORE_MOST
		)
	end
	if small then
		return math.min(
			GuideRules.SMALL_MORE_FIRST + GuideRules.SMALL_MORE_STEP * round,
			GuideRules.SMALL_MORE_MOST
		)
	end
	return math.min(GuideRules.MORE_FIRST + GuideRules.MORE_STEP * round, GuideRules.MORE_MOST)
end

local function stepOf(
	at: unknown,
	small: boolean?,
	levels: boolean?,
	pace: boolean?,
	loud: boolean?,
	oneCrate: boolean?,
	two: boolean?,
	shampoo: boolean?,
	early: boolean?,
	first: boolean?
): Step?
	if type(at) ~= "number" or at ~= at or at % 1 ~= 0 or at < 1 or at > MAX_AT then
		return nil
	end
	local list, base = GuideRules.listAt(at)
	if base == 0 and small then
		list = SMALL_STEPS
	end -- (goalPath) the other lists' goals are already small
	if first and base == GuideRules.VARIETY_BASE then
		list = GuideRules.EARLY_LIST -- (shampooEarly)
	end
	local place = at - base
	local fixed = list[place]
	if fixed and base == GuideRules.TEN_BASE then
		return fixed -- (questTen) as written, whatever the other goal switches say
	end
	if fixed and early and base == GuideRules.VARIETY_BASE then
		-- (indexEarly) the Index goal and the gift hunt trade places
		local other = GuideRules.EARLY_SWAPS[fixed.id]
		fixed = if other then EARLY_STEPS[other] or fixed else fixed
	end
	if fixed then
		if base > 0 and two and fixed.id == FirstLoudRules.GOAL_ID then
			return GuideRules.TWO_FIRST -- (firstTwo), ahead of firstLoud's four
		end
		if base > 0 and loud and fixed.id == FirstLoudRules.GOAL_ID then
			return GuideRules.LOUD_FIRST -- (firstLoud)
		end
		if oneCrate and fixed.id == CrateGoalRules.STEP then
			return GuideRules.CRATE_ONE -- (crateGoal)
		end
		if base > 0 and shampoo and fixed.id == ShampooGoalRules.IN_PLACE_OF then
			return GuideRules.SHAMPOO_STEP -- (shampooGoal), ahead of toolLevels' brush
		end
		local swap = if base > 0
			then (if levels then GuideRules.LEVEL_SWAPS[fixed.id] else nil) or (if pace
				then GuideRules.PACE_SWAPS[fixed.id]
				else nil)
			else nil
		return swap or fixed
	end
	local goal = GuideRules.moreGoal(place - #list, small, pace)
	return {
		id = GuideRules.MORE_ID,
		text = `Wash {goal} cats`,
		goal = goal,
		coins = goal * (if pace then GuideRules.PACE_MORE_PAY else GuideRules.MORE_PAY),
		picture = "Sponge",
		counts = "any",
		flags = {},
	}
end

-- The step at `at`: one of STEPS, or past them the "Wash N cats" for that round. Nil for a number that is no step.
-- `small` is whether guideSmall is on: the same step with its smaller goal and pay. `levels` is whether toolLevels is
-- on: PATH's LEVEL_SWAPS stand in for their steps. `loud` is firstLoud: PATH's first goal is LOUD_FIRST.
-- `oneCrate` is crateGoal: the crate goal is CRATE_ONE. `two` is firstTwo: PATH's first goal is TWO_FIRST.
-- `shampoo` is shampooGoal with spaSupplies (ShampooGoalRules.on): PATH's "Wash 5 cats" place is SHAMPOO_STEP.
-- `early` is indexEarly: VARIETY's Index goal and gift hunt trade places (EARLY_SWAPS).
-- `first` is shampooEarly (ShampooGoalRules.early): VARIETY is EARLY_LIST.
function GuideRules.stepAt(
	at: unknown,
	small: boolean?,
	levels: boolean?,
	pace: boolean?,
	word: boolean?,
	loud: boolean?,
	oneCrate: boolean?,
	two: boolean?,
	shampoo: boolean?,
	early: boolean?,
	first: boolean?
): Step?
	local found = stepOf(at, small, levels, pace, loud, oneCrate, two, shampoo, early, first)
	if found ~= nil and word and string.find(found.text, "Tier %d") then
		local copy = table.clone(found :: any)
		copy.text = string.gsub(found.text, "%f[%a]Tier (%d)", "Level %1")
		return (table.freeze(copy) :: any) :: Step
	end
	return found
end

-- The step at `at` under the switches `isOn` reads (a place on TEN reads none of them: guideSmall, toolLevels, goalPace, goalLevelWord,
-- firstLoud, crateGoal, firstTwo, shampooGoal, indexEarly, shampooEarly, marketFree).
function GuideRules.stepNow(at: unknown, isOn: IsOn): Step?
	local found = GuideRules.stepAt(
		at,
		isOn(GuideRules.SMALL_FLAG),
		isOn(GuideRules.LEVELS_FLAG),
		isOn(GuideRules.PACE_FLAG),
		isOn(GuideRules.WORD_FLAG),
		isOn(GuideRules.LOUD_FLAG),
		isOn(GuideRules.CRATE_FLAG),
		isOn(GuideRules.TWO_FLAG),
		ShampooGoalRules.on(isOn),
		isOn(GuideRules.EARLY_FLAG),
		ShampooGoalRules.early(isOn)
	)
	return GuideRules.marketed(found, isOn) -- (marketFree)
end

-- Goals taken off the track, one switch each (issue 4185; Derek 2026-12-23: "remove the visit leaderboards goal",
-- "remove the visit whats new goal from goals", "remove the fuse 3 goal also"). GONE is the goal's id and the switch
-- that removes it: with it on the goal is never offered, so the guide passes it as it passes a goal whose feature is
-- off: a save on it moves to the next goal at the server's next check, with no pay, and a save before it never sees
-- it. The list keeps its place, so no saved `at` moves. The visitor goal went the same way (issue 4280; Derek
-- 2026-12-24: "remove the wash a special visitors cat goal"); the visitors themselves stay (SpecialRules). So did the
-- muddy one (issue 4291; the same day: "remove wash 2 muddy cats goal not needed") and "Open 1 crate" (issue 4592;
-- 2026-12-25: "remove the open one crate main quest. It just doesn't work well"); the earlier "Open a crate" stays, since
-- "Give Jo a pet" after it needs that pet. A counting goal finished before its switch went on, and still waiting for
-- its Claim, is paid first (earned).
GuideRules.GONE = table.freeze({
	visitBoards = "boardsGoalGone", -- "Visit the Top Players board"
	visitBoard = "newsGoalGone", -- "Visit the What's new board"
	fuse1 = "fuseGoalGone", -- "Fuse three pets"
	special1 = CrateGoalRules.VISITOR_GONE_FLAG, -- "Wash a special visitor's cat"
	dirty1 = "muddyGoalGone", -- "Wash 2 muddy cats"
	[CrateGoalRules.STEP] = CrateGoalRules.GONE_FLAG, -- "Open 1 crate"
}) :: { [string]: string }

-- (issue 4291) The place and the size of a list as the card counts them ("15 / 31"): `place` on `list` with the goals
-- GONE takes off under `isOn` left out. No swap of goals moves a GONE one, so the list's own ids are enough.
-- (switch questCount, issue 4465) With `offered`, the builds the Build window has, a goal is counted only when it can
-- come up at all (available): the big plots have no Garden, so its goal is passed over and the last one reads 26 / 26.
function GuideRules.counted(
	list: { Step },
	place: number,
	isOn: IsOn,
	offered: Offered?
): (number, number)
	local at, total = 0, 0
	for index, which in list do
		local gone = GuideRules.GONE[which.id]
		local counts = gone == nil or not isOn(gone)
		if offered ~= nil then
			counts = GuideRules.available(which, isOn, offered)
		end
		if counts then
			total += 1
			if index <= place then
				at += 1
			end
		end
	end
	return math.max(at, 1), total
end

-- Whether every switch a step needs is on, and (issue 2305) a build step's build is offered: a step never asks for
-- a build the Build window does not have.
function GuideRules.available(which: Step, isOn: IsOn, offered: Offered?): boolean
	local gone = GuideRules.GONE[which.id]
	if gone ~= nil and isOn(gone) then
		return false -- (boardsGoalGone, newsGoalGone, fuseGoalGone, visitorGoalGone, muddyGoalGone, crateGoalGone)
	end
	for _, flag in which.flags do
		if not isOn(flag) then
			return false
		end
	end
	local id = which.build
	if id ~= nil and offered ~= nil and not offered(id) then
		return false
	end
	return true
end

-- (issue 4592) Whether `guide` is on a goal taken off the track that it had already finished counting: the player
-- earned it, so it still waits for its Claim (or pays by itself) before the guide moves on. A count starts at 0 on
-- every goal and a removed goal counts nothing, so only a goal finished before its switch went on gets here.
local function earned(guide: Guide, current: Step, isOn: IsOn): boolean
	local gone = GuideRules.GONE[current.id]
	return gone ~= nil and isOn(gone) and current.counts ~= nil and guide.count >= current.goal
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
	local checkin = owned.checkin
	local gifts = owned.playGifts
	local out: State = {
		hireJo = jo ~= nil,
		sponge2 = owned.tools.BubbleSoap == true,
		brush2 = owned.tools.ProBrush == true, -- (toolLevels) the Brush's level 2
		crate1 = #owned.pets > 0,
		petJo = helperPet,
		joLevel2 = jo ~= nil and jo.level >= 2,
		hireSam = owned.workers.Sam ~= nil,
		indexClaim = next(owned.indexClaims) ~= nil,
		fuse1 = starred,
		-- (goalPath) PATH's own steps
		playGift = gifts ~= nil and (tonumber(gifts.got) or 0) > 0,
		checkin = checkin ~= nil
			and ((tonumber(checkin.lastDay) or 0) > 0 or (tonumber(checkin.days) or 0) > 0),
	}
	-- (issue 2305) every build step from its own build: finished (and tapped) when `built`, else started or built.
	-- `<id>Started` says started or built for each, for onboarding_v3's "started" steps (TelemetryRules.v3Facts).
	for _, list in { GuideRules.STEPS, GuideRules.PATH, GuideRules.VARIETY } do
		for _, which in list do
			local id = which.build
			if id ~= nil then
				local started = going(id)
				out[which.id] = if which.built then owned.stations[id] == true else started
				out[`{which.id}Started`] = started
			end
		end
	end
	out.hotel = out.hotel == true or owned.expansionUnlocked == true
	-- (questTen) the hotel stands, and Bubble Shampoo was used once
	out.hotelBuilt = owned.stations.CatHotel == true or owned.expansionUnlocked == true
	out[ShampooGoalRules.USE_STEP] = ShampooGoalRules.used(owned :: any)
	-- (goalVariety) the gift and the stands
	for id, done in GoalVarietyRules.state(owned.goalMore, nil, owned.marketFree) do
		out[id] = done
	end
	return out
end

local function allOff(_flag: string): boolean
	return false
end

-- Whether a state step is done.
local function doneState(which: Step, state: State): boolean
	return which.counts == nil and state[which.holds or which.id] == true
end

-- Where each step of the list with that base stands under `isOn`, by its id, and the list's length.
local function placesOn(base: number, isOn: IsOn): ({ [string]: number }, number)
	local places: { [string]: number } = {}
	local list = GuideRules.listNow(base + 1, isOn)
	for index = 1, #list do
		local which = GuideRules.stepNow(base + index, isOn)
		if which then
			places[which.id] = index
		end
	end
	return places, #list
end

-- (questTen) Moves a guide from another list to TEN: past the last of the ten its old list is past, so nothing is paid
-- twice, then past the ones done already, which pay nothing. A save on the old first quest keeps its count. The caller
-- pays a reward that waits on the old list before it moves the save.
local function toTen(guide: Guide, isOn: IsOn, state: State)
	local _, fromBase = GuideRules.listAt(guide.at)
	local place = guide.at - fromBase
	local places, length = placesOn(fromBase, isOn)
	local target = 1
	for index, which in GuideRules.TEN do
		local old = places[TEN_OLD_ID[which.id] or which.id]
		if old ~= nil and old < place then
			target = index + 1
		end
	end
	if place > length then
		target = #GuideRules.TEN + 1
	end
	local same = target == 1 and places[GuideRules.TEN[1].id] == place
	while GuideRules.TEN[target] and doneState(GuideRules.TEN[target], state) do
		target += 1
	end
	guide.at = GuideRules.TEN_BASE + target
	if not same then
		guide.count = 0
	end
end

-- (questTen) Back from TEN to the list with that base: the same quest there, else the next of the ten it has; past the
-- end stays past the end.
local function offTen(guide: Guide, base: number, isOn: IsOn)
	local place = guide.at - GuideRules.TEN_BASE
	local places, length = placesOn(base, isOn)
	local target, same = length + 1, false
	for index = place, #GuideRules.TEN do
		local id = GuideRules.TEN[index].id
		local found = places[TEN_OLD_ID[id] or id]
		if found then
			target, same = found, index == place
			break
		end
	end
	guide.at = base + target
	if not same then
		guide.count = 0
	end
end

-- (goalPath) Moves a guide to PATH when `path` is on, or back to STEPS when it is off, and says whether it moved. A
-- save goes to the same step on the other list when that list has it, else to the next one of its own steps that the
-- other list has; past the end it keeps its "Wash N cats" round. The count stays only on the same step. Steps of the
-- other list before the new place are passed, as a save that did them in another order. The caller treats the step
-- it lands on as just started (a state step already done is skipped with no pay, or waits for Claim).
-- (questTen) On to TEN and off it the move has rules of its own (toTen, offTen), which need `isOn` and `state`.
function GuideRules.follow(
	guide: Guide,
	path: boolean | number,
	isOn: IsOn?,
	state: State?
): boolean
	local base = baseOf(path)
	local from, fromBase = GuideRules.listAt(guide.at)
	if fromBase == base then
		return false
	end
	if base == GuideRules.TEN_BASE then
		toTen(guide, isOn or allOff, state or {})
		return true
	elseif fromBase == GuideRules.TEN_BASE then
		offTen(guide, base, isOn or allOff)
		return true
	end
	local into: { Step } = if base == GuideRules.VARIETY_BASE
		then GuideRules.VARIETY
		elseif base == GuideRules.PATH_BASE then GuideRules.PATH
		else GuideRules.STEPS
	local place = guide.at - fromBase
	local target: number? = nil
	local same = false
	if place > #from then
		target = #into + (place - #from) -- the same "Wash N cats" round
		same = true
	else
		for index = place, #from do
			for found, other in into do
				if other.id == from[index].id then
					target = found
					same = index == place
					break
				end
			end
			if target then
				break
			end
		end
	end
	guide.at = base + (target or #into + 1)
	if not same then
		guide.count = 0
	end
	return true
end

-- Adds one wash's facts to the current step when it counts one of them. True when the count moved.
function GuideRules.count(guide: Guide, facts: Facts, isOn: IsOn, offered: Offered?): boolean
	local current = GuideRules.stepNow(guide.at, isOn)
	if
		current == nil
		or current.counts == nil
		or not GuideRules.available(current, isOn, offered)
		or GuideRules.ended(current, isOn) -- (goalEnd) nothing past the fixed list counts
	then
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
-- guide just made (GuideRules.new), whose first step has only now become current. `offered` (issue 2305) skips a
-- build step whose build is not offered.
function GuideRules.settle(
	guide: Guide,
	state: State,
	isOn: IsOn,
	fresh: boolean?,
	offered: Offered?
): { Step }
	local done: { Step } = {}
	local entering = fresh == true
	for _ = 1, LONGEST + 8 do
		local current = GuideRules.stepNow(guide.at, isOn)
		if current == nil then
			guide.at, guide.count = 1, 0
			break
		end
		local holds = doneState(current, state)
		local offTrack = not GuideRules.available(current, isOn, offered)
			and not earned(guide, current, isOn)
		if offTrack or (entering and holds) then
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
function GuideRules.ready(guide: Guide, state: State, isOn: IsOn, offered: Offered?): boolean
	for _ = 1, LONGEST + 8 do
		local current = GuideRules.stepNow(guide.at, isOn)
		if current == nil then
			guide.at, guide.count = 1, 0
			return false
		end
		if GuideRules.available(current, isOn, offered) or earned(guide, current, isOn) then
			if current.counts ~= nil then
				return guide.count >= current.goal
			end
			return doneState(current, state)
		end
		guide.at += 1 -- skipped
		guide.count = 0
	end
	return false
end

-- (guideClaim) The player's Claim: the step it pays, with the next one made current, or nil when nothing waits.
function GuideRules.claim(guide: Guide, state: State, isOn: IsOn, offered: Offered?): Step?
	if not GuideRules.ready(guide, state, isOn, offered) then
		return nil
	end
	local done = GuideRules.stepNow(guide.at, isOn)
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
