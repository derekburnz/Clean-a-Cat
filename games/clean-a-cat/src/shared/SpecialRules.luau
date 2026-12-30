--!strict
-- SpecialRules: special visitors (issue 510, switch specialVisitors). The owner's picks on the plan page, 2026-11-25:
-- "special customers appear that expire that only I can take their cats and have them have the really cool cat
-- designs", and "Dont make crates always drop from rare visitors also but have it be a rare possibility maybe script
-- the first one to drop a crate and make a rare customer come within the first 5 minutes so they stay".
-- Now and then a special visitor joins the front of the line with one of the special cats (CatRules.SPECIAL_CATS),
-- always at dirt level 4, paying the most. Workers never take them. Their heart bar runs and at empty they leave, like
-- any customer. The first visitor of a save comes at about 4:00 of play with a very long bar, and washing their cat
-- always gives a crate; after that a crate is a rare chance. One visitor per spa at a time.
-- The numbers are Design-Agent's in docs/design/clean-a-cat/tuning.md, section 9; change them there and here
-- together. Pure, so tests/specs/SpecialRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local IndexRules = require(script.Parent:WaitForChild("IndexRules"))

local SpecialRules = {}

SpecialRules.FLAG = "specialVisitors"
SpecialRules.FIRST_AT = 4 * 60 -- seconds of play: special.first
SpecialRules.FIRST_AFTER_JOIN = 30 -- at least this long after a join, so a returning save is not met at the door
SpecialRules.EVERY_MIN = 8 * 60 -- special.every: a random 8 to 15 minutes of play after the last one
SpecialRules.EVERY_MAX = 15 * 60
-- build.VipRoom.effect (switch tubBuilds, issue 515): with the VIP Room built, every 5 to 10 minutes instead
SpecialRules.VIP_EVERY_MIN = 5 * 60
SpecialRules.VIP_EVERY_MAX = 10 * 60
-- (switch moreSpecials, issue 4703; Derek 2026-12-25: "the special cats rarely come and to make it more common") The
-- wait above starts over at every join, so a player back for 10 minutes met no visitor at all 7 times in 10. With it
-- on the first visitor of a visit to a save past its scripted one is due after a random 2 to 4 minutes of play, and
-- each later one 5 to 8 minutes after the last (special.back and special.often in tuning.md).
SpecialRules.MORE_FLAG = "moreSpecials"
SpecialRules.BACK_MIN = 2 * 60
SpecialRules.BACK_MAX = 4 * 60
SpecialRules.OFTEN_MIN = 5 * 60
SpecialRules.OFTEN_MAX = 8 * 60
-- (switch specialSoon, issue 5214; Derek 2026-12-29: "make a scripted special customer early and them more common so
-- people stay seeing cool cats") With it on a save's scripted first visitor is due at SOON_FIRST_AT, just before the
-- counter's second place opens (SpaRules.TUTORIAL_TWO_AT), so its cat waits in view in the minutes most new players
-- leave. Its wash is a short one: SOON_FIRST_DIRT and no blow dry. The sure crate waits for the next visitor's cat, so
-- none lights up Pets in the middle of the first quests. The later ones come sooner than moreSpecials' too.
SpecialRules.SOON_FLAG = "specialSoon"
SpecialRules.SOON_FIRST_AT = 110
SpecialRules.SOON_FIRST_DIRT = 1 -- DirtRules' level. The device dries every cat from level 2 (DirtStepRules.DRY_FROM)
SpecialRules.SOON_BACK_MIN = 60
SpecialRules.SOON_BACK_MAX = 2 * 60
SpecialRules.SOON_OFTEN_MIN = 3 * 60
SpecialRules.SOON_OFTEN_MAX = 5 * 60
SpecialRules.CRATE_CHANCE = 0.05 -- special.crateChance
SpecialRules.CRATE_KIND = "normal" -- the crate a visitor leaves (save.crates key)
-- The Player attribute with the count of normal crates held, for the crates' HUD and open (issue 511).
SpecialRules.CRATES_ATTRIBUTE = "Crates_normal"
-- save.asks keys: the first visitor's cat was washed and its crate given; from then on visits are random.
SpecialRules.FIRST_DONE = "visitorFirst"
SpecialRules.FIGURE_ATTRIBUTE = "Special" -- true on a visitor's figure in the line
-- Model-Agent's special customers (CleanACat_NPC_Customer_<name>, with the royal carrier).
SpecialRules.LOOKS = table.freeze({ "Vivi", "Rex", "Pearl" }) :: { string }
SpecialRules.CARRIER = "CleanACat_Prop_CarrierRoyal"

-- The least and most seconds of play until the next visitor of a save past its scripted first one. `vip` whether the
-- VIP Room is built, `more` the switch moreSpecials, `met` whether a visitor came already since this join, `sooner`
-- the switch specialSoon.
function SpecialRules.waits(
	vip: boolean?,
	more: boolean?,
	met: boolean?,
	sooner: boolean?
): (number, number)
	if sooner and not met then
		return SpecialRules.SOON_BACK_MIN, SpecialRules.SOON_BACK_MAX
	elseif sooner then
		return SpecialRules.SOON_OFTEN_MIN, SpecialRules.SOON_OFTEN_MAX
	elseif more and not met then
		return SpecialRules.BACK_MIN, SpecialRules.BACK_MAX
	elseif more then
		return SpecialRules.OFTEN_MIN, SpecialRules.OFTEN_MAX
	elseif vip then
		return SpecialRules.VIP_EVERY_MIN, SpecialRules.VIP_EVERY_MAX
	end
	return SpecialRules.EVERY_MIN, SpecialRules.EVERY_MAX
end

-- When the next visitor is due, in seconds of play. `played` is the save's play now, `joinedAt` its play at this
-- session's join, `firstDone` whether the first visitor's crate was given. `random()` is in [0, 1). `often` (a live
-- event's visitors effect) divides the wait. `vip`, `more`, `met` and `sooner` are waits'.
function SpecialRules.dueAt(
	played: number,
	joinedAt: number,
	firstDone: boolean,
	random: () -> number,
	vip: boolean?,
	often: number?,
	more: boolean?,
	met: boolean?,
	sooner: boolean?
): number
	if not firstDone then
		return math.max(
			if sooner then SpecialRules.SOON_FIRST_AT else SpecialRules.FIRST_AT,
			joinedAt + SpecialRules.FIRST_AFTER_JOIN
		)
	end
	local least, most = SpecialRules.waits(vip, more, met, sooner)
	-- (switch liveEvents, issue 1399) a live event's visitors effect: this many times as often, 1 to 3
	local times = if type(often) == "number" and often == often then math.clamp(often, 1, 3) else 1
	return played + (least + random() * (most - least)) / times
end

-- (switch specialGoal, issue 1940; Derek 2026-12-06: "the wash a special visitors cat goal doesn't seem to work")
-- The goal counts a visitor's cat washed by hand while it is the current goal, and a visitor comes only every 8 to
-- 15 minutes of play, so the goal sat there with nobody to wash. While that goal is the current one a visitor is due
-- within GOAL_SOON seconds of play instead (one at a time, as ever).
SpecialRules.GOAL_FLAG = "specialGoal"
SpecialRules.GOAL_STEP = "special1" -- GuideRules' step "Wash a special visitor's cat"
SpecialRules.GOAL_SOON = 30

-- When the next visitor is due with the goal `wanted` (the current goal asks for one): never later than GOAL_SOON
-- from `played`, never later than `due` already was.
function SpecialRules.soon(due: number, played: number, wanted: boolean): number
	if not wanted or due ~= due or played ~= played then
		return due
	end
	return math.min(due, played + SpecialRules.GOAL_SOON)
end

-- (switch starOnly, issue 3281; Derek 2026-12-16: "the popups like this cat has arrived only you can wash it are too
-- big instead of that pop up just show the star above the customer ... maybe a red exclamation mark for a players
-- first one but not a pop up adds too much bloat") With it on a visitor's arrival shows no notice card and no guide
-- card: the star over their head (Effects/VisitorArrival) says it, and it carries a small red "!" while the save has
-- not washed a visitor's cat yet.
SpecialRules.STAR_FLAG = "starOnly"
-- On the Player, set by the server as a visitor walks in (starOnly): true while the first visitor's cat of the save
-- has not been washed, false after.
SpecialRules.FIRST_ATTRIBUTE = "VisitorFirst"
-- On a visitor's figure, set on this device by VisitorController: true while its star carries the red mark
-- (Effects/VisitorArrival.FIRST_ATTRIBUTE, the same word).
SpecialRules.MARK_ATTRIBUTE = "FirstMark"

-- Whether a visitor's arrival is announced with a card (the server's notice, Suds's guide card).
function SpecialRules.announces(isOn: (string) -> boolean): boolean
	return not isOn(SpecialRules.STAR_FLAG)
end

-- Whether the visitor's star carries the red first time mark. `attribute` is the Player's FIRST_ATTRIBUTE as read.
function SpecialRules.firstMark(isOn: (string) -> boolean, attribute: unknown): boolean
	return isOn(SpecialRules.STAR_FLAG) and attribute == true
end

-- (specialSoon) How many visitors' cats `index` (save.index) has washed. FIRST_DONE is the crate's mark, given only with
-- the second one now, so the first is told by this.
function SpecialRules.washed(index: { [string]: IndexRules.Entry }): number
	return IndexRules.washedCount(index, CatRules.specialsFor(true))
end

-- (specialSoon) Whether the crate still owed waits for the next visitor: this wash was the save's first of one. `isNew`
-- whether the wash stamped its cat, `washed` the count with it.
function SpecialRules.crateWaits(
	firstDone: boolean,
	isNew: boolean,
	washed: number,
	sooner: boolean
): boolean
	return sooner and not firstDone and isNew and washed <= 1
end

-- (specialSoon) The dirt level a visitor's cat comes at, else `level` (DirtRules.SPECIAL_LEVEL). `first`: the save has
-- not washed a visitor's cat yet.
function SpecialRules.dirtFor(first: boolean, sooner: boolean, level: number): number
	return if first and sooner then SpecialRules.SOON_FIRST_DIRT else level
end

-- Which special cat a visitor brings.
function SpecialRules.pickCat(random: () -> number): string
	local cats = CatRules.specialCats() -- (catVariants) with its two while that switch is on
	return cats[math.clamp(math.floor(random() * #cats) + 1, 1, #cats)]
end

-- Whether washing a visitor's cat gives a crate: always for the first visitor of a save, else CRATE_CHANCE.
function SpecialRules.dropsCrate(firstDone: boolean, random: () -> number): boolean
	return not firstDone or random() < SpecialRules.CRATE_CHANCE
end

-- The visitor's look for a special cat, by its place in SPECIAL_CATS, so a cat always comes with the same person.
function SpecialRules.lookFor(cat: string): string
	local at = table.find(CatRules.specialsFor(true), cat) or 1
	return SpecialRules.LOOKS[(at - 1) % #SpecialRules.LOOKS + 1]
end

return table.freeze(SpecialRules)
