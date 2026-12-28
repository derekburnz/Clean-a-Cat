--!strict
-- GuideViewRules: what the side panel (UI/HUD/QuestTracker) shows for the guide quest (switch guideQuest, issue 1581,
-- Design-Agent's half). Gameplay's GuideRules holds the steps and GuideService sets the Player attributes; this turns
-- the current step into the panel's line. Pure, so tests/specs/GuideViewRules.spec.luau covers it.
--
--   GuideViewRules.line(at, count)   the panel's line for these attribute values, or nil when there is no step:
--                                    { text, picture, progress ("1 / 3", nil for a step that is done in one go),
--                                      reward ("+20") }
--
-- One step at a time with its picture, so a child who cannot read sees what to do next; the coins it pays show beside
-- it with the coin picture.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local GoalVarietyRules = require(script.Parent:WaitForChild("GoalVarietyRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local ShampooGoalRules = require(script.Parent:WaitForChild("ShampooGoalRules"))

local GuideViewRules = {}

GuideViewRules.TITLE = "Next goal"

-- `id` is the step's id; `ready` (guideClaim) is true while the step waits for the player's Claim.
export type Line = {
	text: string,
	picture: string,
	progress: string?,
	reward: string,
	id: string?,
	ready: boolean?,
	-- (gettingStarted, issue 2210) the step's place in its fixed list and the list's length; nil past the list
	place: number?,
	total: number?,
}

-- Switch guideGo (issue 1894, Derek 2026-12-06: "if any person is lost on a next goal should be able to click go and
-- it will either open the menu where they need to do something or point temporarily for what they need to do for
-- example if its \"start 3rd tub upgrade\" have it open build menu when clicked or \"clean 3 cats\" point at next cat
-- in line"). The side panel gets a Go button: `window` is the window it opens when that window's HUD button is on
-- screen, and `spot` names where the floor arrow points when it is not, or for a step done in the spa itself.
GuideViewRules.GO_FLAG = "guideGo"
GuideViewRules.GO = "Go"
GuideViewRules.CLAIM = "Claim"
GuideViewRules.GO_SECONDS = 12 -- how long Go's floor arrow stays

export type Go = { window: string?, spot: string }

local GO: { [string]: Go } = {
	hireJo = { window = "Helpers", spot = "jo" },
	joLevel2 = { window = "Helpers", spot = "jo" },
	hireSam = { window = "Helpers", spot = "sam" },
	sponge2 = { window = "Build", spot = "tools" },
	brush2 = { window = "Build", spot = "tools" }, -- (toolLevels) Upgrade the Brush
	secondTub = { window = "Build", spot = "builder" },
	thirdTub = { window = "Build", spot = "builder" },
	fourthTub = { window = "Build", spot = "builder" },
	garden = { window = "Build", spot = "builder" },
	crate1 = { window = "Crate", spot = "crate" },
	petJo = { window = "Pets", spot = "jo" },
	fuse1 = { window = "Pets", spot = "crate" },
	indexClaim = { window = "CatIndex", spot = "line" },
	-- (goalPath, issue 2182) PATH's own steps
	checkin = { window = "Checkin", spot = "line" },
	seats1 = { window = "Build", spot = "builder" },
	counter1 = { window = "Build", spot = "builder" },
	spaTier2 = { window = "Build", spot = "builder" },
	spaTier3 = { window = "Build", spot = "builder" },
	hotel = { window = "Build", spot = "builder" },
	-- (issue 2305) the pieces Spa Tier 3 needs
	counter2 = { window = "Build", spot = "builder" },
	seats2 = { window = "Build", spot = "builder" },
	-- (goalVariety, issue 3365) the personal gift, and the open crates goal (the crate window or the held crate's spot)
	findGift = { spot = "gift" },
	crates3 = { window = "Crate", spot = "crate" },
	-- (shampooGoal, issue 4167) the Supplies tab; GuideController leads to the next cat instead once the shampoo is
	-- ready, or while there is none to use and too few coins for a pack (ShampooGoalRules.stage)
	[ShampooGoalRules.STEP] = { window = ShampooGoalRules.WINDOW, spot = "line" },
	[ShampooGoalRules.BUY_STEP] = { window = ShampooGoalRules.WINDOW, spot = "line" }, -- (shampooEarly)
	[ShampooGoalRules.USE_STEP] = { window = ShampooGoalRules.WINDOW, spot = "line" }, -- (questTen)
}
-- (goalVariety) a stand visit points at the stand itself: spot "stand:<station>"
GuideViewRules.STAND_SPOT = "stand:"
local LINE: Go = { spot = "line" } -- every wash, bow and visitor step: the next cat in line
-- (switch goPlayGift, issue 2960) "Open a play gift" opens the play gifts card (PlayGiftLadder.WINDOW) instead of
-- leading to the line, so Go and the stuck pointer show the gift
local PLAY_GIFT: Go = { window = "PlayGifts", spot = "line" }

-- (switch goArrow, issue 2640, Derek 2026-12-09: "clicking things like go on the give jo a pet shows and arrow towards
-- the helper tub when it should do things like open the pet menu and highlight/point at where to equip pet for her")
-- Go opens its window even when the HUD button is in the tray, and the yellow arrow (UI/GuideArrow) points at the
-- one button inside it: a Build row's Buy or Build (`kind`, `row`), a helper card's Hire or Level up (`helper`,
-- `button`), or with a helper's pet slot picked (`slot`), a pet to tap. nil: the window alone, no button inside.
GuideViewRules.ARROW_FLAG = "goArrow"
GuideViewRules.ARROW_SECONDS = 300 -- the arrow goes after this even when the goal is not done
export type Target = {
	kind: string?,
	row: string?,
	helper: string?,
	button: string?,
	slot: string?,
	supply: string?, -- (shampooGoal) a Supplies row: its Buy, then its Use (ShampooGoalRules.button)
}
local TARGETS: { [string]: Target } = {
	sponge2 = { kind = "tool", row = "BubbleSoap" },
	brush2 = { kind = "tool", row = "ProBrush" }, -- (toolLevels)
	hireJo = { helper = "Jo", button = "Hire" },
	joLevel2 = { helper = "Jo", button = "Level" },
	hireSam = { helper = "Sam", button = "Hire" },
	petJo = { slot = "Jo1" }, -- PetsWindow's slot id for Jo's first pet
	[ShampooGoalRules.STEP] = { supply = ShampooGoalRules.ITEM },
	[ShampooGoalRules.BUY_STEP] = { supply = ShampooGoalRules.ITEM }, -- (shampooEarly) its Buy alone
	[ShampooGoalRules.USE_STEP] = { supply = ShampooGoalRules.ITEM }, -- (questTen)
}

-- The button inside Go's window for the step with this id, or nil.
function GuideViewRules.target(id: string?): Target?
	if id == nil then
		return nil
	end
	local own = TARGETS[id]
	if own then
		return own
	end
	for _, list in { GuideRules.STEPS, GuideRules.PATH, GuideRules.VARIETY } do
		for _, which in list do
			if which.id == id and which.build ~= nil then
				return { kind = "build", row = which.build }
			end
		end
	end
	return nil
end

-- Where Go takes the player for the step with this id.
function GuideViewRules.go(id: string?, isOn: ((string) -> boolean)?): Go
	if id == "playGift" and (isOn or LiveFlags.isOn)("goPlayGift") then
		return PLAY_GIFT
	end
	local stand = GoalVarietyRules.standOf(id)
	if stand then
		return { spot = GuideViewRules.STAND_SPOT .. stand.station }
	end
	return (if id then GO[id] else nil) or LINE
end

-- (switch goalPics, issue 2002, Derek 2026-12-07: "improve some of the next goal icons like wash 2 cats could be a tub
-- with a cat not a sponge") each goal's picture shows the thing itself, from pictures the game already has: a cat in
-- a bath for the wash goals, the helper's own face, the build's own picture.
GuideViewRules.PICS_FLAG = "goalPics"
local PICS: { [string]: string } = {
	wash3 = "QuestWash",
	wash10 = "QuestWash",
	wash50 = "QuestWash",
	washMore = "QuestWash",
	wash1 = "QuestWash", -- (goalPath) PATH's wash goals
	wash5 = "QuestWash",
	wash20 = "QuestWash",
	bows3 = "QuestBow",
	dirty1 = "QuestMuddy",
	special1 = "QuestSpecial",
	hireJo = "StaffJo",
	joLevel2 = "StaffJo",
	hireSam = "StaffSam",
	secondTub = "ShopBuildSecondTub",
	thirdTub = "ShopBuildThirdTub",
	fourthTub = "ShopBuildFourthTub",
	garden = "ShopBuildGarden",
	spaTier2 = "ShopBuildSpaTier2", -- (goalPath) the spa front at that tier
	spaTier3 = "ShopBuildSpaTier3",
}

-- The Icons name to draw for `line`: its own picture, or with goalPics on the better one for its step.
function GuideViewRules.pictureOf(line: Line, isOn: (flag: string) -> boolean): string
	local better = if line.id then PICS[line.id] else nil
	return if better and isOn(GuideViewRules.PICS_FLAG) then better else line.picture
end

-- (switch questCount, issue 4465) The builds the Build window has now, so a goal for a build that is not there is not
-- counted; nil with the switch off, and every goal is counted as before. The server passes the same goals over
-- (GuideService's offeredNow).
GuideViewRules.COUNT_FLAG = "questCount"
local function offeredNow(): GuideRules.Offered?
	if not LiveFlags.isOn(GuideViewRules.COUNT_FLAG) then
		return nil
	end
	local set: { [string]: boolean } = {}
	for _, id in BuildRules.offered(LiveFlags.isOn) do
		set[id] = true
	end
	return function(id: string): boolean
		return set[id] == true
	end
end

-- `small` is whether the switch guideSmall is on (GuideRules.SMALL_FLAG): the step's smaller goal and pay.
-- `levels` is whether toolLevels is on (GuideRules.LEVELS_FLAG): PATH's swapped steps. `pace` is goalPace and `word`
-- goalLevelWord (GuideRules.PACE_FLAG, WORD_FLAG), `loud` firstLoud (GuideRules.LOUD_FLAG). `ended` is goalEnd
-- (GuideRules.END_FLAG): past the fixed list there is no line, so no card, Go or arrow.
-- `oneCrate` is crateGoal (GuideRules.CRATE_FLAG): the crate goal is one crate.
-- `two` is firstTwo (GuideRules.TWO_FLAG): the first goal is "Wash 2 cats". Left out, the switch itself is read, so
-- the controllers that draw the line need no change (issue 4134). `shampoo` is shampooGoal with spaSupplies
-- (ShampooGoalRules.on), read the same way when left out, as is `early`, indexEarly (GuideRules.EARLY_FLAG),
-- and `first`, shampooEarly (ShampooGoalRules.early).
function GuideViewRules.line(
	at: unknown,
	count: unknown,
	small: boolean?,
	ready: unknown?,
	levels: boolean?,
	pace: boolean?,
	word: boolean?,
	loud: boolean?,
	ended: boolean?,
	oneCrate: boolean?,
	two: boolean?,
	shampoo: boolean?,
	early: boolean?,
	first: boolean?
): Line?
	local isTwo = if two == nil then LiveFlags.isOn(GuideRules.TWO_FLAG) else two
	local isShampoo = if shampoo == nil then ShampooGoalRules.on(LiveFlags.isOn) else shampoo
	local isEarly = if early == nil then LiveFlags.isOn(GuideRules.EARLY_FLAG) else early
	local isFirst = if first == nil then ShampooGoalRules.early(LiveFlags.isOn) else first
	local current = GuideRules.marketed(
		GuideRules.stepAt(
			at,
			small,
			levels,
			pace,
			word,
			loud,
			oneCrate,
			isTwo,
			isShampoo,
			isEarly,
			isFirst
		),
		LiveFlags.isOn -- (marketFree, issue 4172) the Market goal's free item wording; the switch itself is read
	)
	if current == nil then
		return nil
	end
	-- (gettingStarted) where the step sits in its fixed list: PATH (goalPath) or STEPS; nil for a "Wash N cats" past it
	local spot = at :: number
	local list, base = GuideRules.listAt(spot)
	-- (questTen) nothing comes after the ten, with goalEnd or without
	if current.id == GuideRules.MORE_ID and (ended or base == GuideRules.TEN_BASE) then
		return nil
	end
	if isFirst and base == GuideRules.VARIETY_BASE then
		list = GuideRules.EARLY_LIST -- (shampooEarly)
	end
	spot -= base
	local place: number?, total: number? = nil, nil
	if list[spot] then
		place, total = GuideRules.counted(list, spot, LiveFlags.isOn, offeredNow()) -- (issue 4291) removed goals are not counted
	end
	local done = if type(count) == "number" and count == count
		then math.max(0, math.floor(count))
		else 0
	return {
		text = current.text,
		picture = current.picture,
		progress = if current.counts ~= nil
			then `{math.min(done, current.goal)} / {current.goal}`
			else nil,
		reward = `+{current.coins}`,
		id = current.id,
		ready = ready == true,
		place = place,
		total = total,
	}
end

return table.freeze(GuideViewRules)
