--!strict
-- QuestViewRules: what the quest book (UI/QuestBook, issue 516) shows, from the server's Quests remote (QuestService):
-- a list of { id, text, goal, progress, coins, weekly, done } with today's daily quests first, and whether this week's
-- crate is taken. A finished quest pays at once, so the book has no Claim button: it shows each quest's progress, a
-- tick once paid, and the weekly crate's pips. Resets are said in plain words, never a clock or "hurry", and nothing is
-- lost by missing a day. Pure, so tests/specs/QuestViewRules.spec.luau covers it.
local PawLess = require(script.Parent:WaitForChild("PawLess"))
local QuestRules = require(script.Parent:WaitForChild("QuestRules"))

local QuestViewRules = {}

-- Player attribute QuestService sets true once the save has played QuestRules' first 6:00 (gdd: "Quests at 6:00"):
-- the HUD button and Suds's tip wait for it.
QuestViewRules.OPEN_ATTRIBUTE = "QuestsOpen"
QuestViewRules.WINDOW = "Quests"
QuestViewRules.TODAY = "Today"
QuestViewRules.TODAY_NOTE = "New quests tomorrow"
QuestViewRules.WEEK = "This week"
QuestViewRules.CRATE_TITLE = "Weekly crate"
-- (questTabs, issue 1519; Derek 2026-12-03: "quests menu looks mid and images too much contraast and hard to read
-- everything / tell between daily and weekly") Today and This week as two tabs, each with its own colour and when
-- it resets, and the weekly crate with one clear bar. Client only; off by default.
QuestViewRules.TABS_FLAG = "questTabs"

export type Entry = {
	id: string,
	text: string,
	goal: number,
	progress: number,
	coins: number,
	weekly: boolean,
	done: boolean,
}

-- Icons names by what a quest counts (QuestRules' `counts`).
local ICONS: { [string]: string } = {
	wash = "Paw",
	bow = "Bow",
	dirty = "Mud",
	dirt4 = "Mud",
	threeStars = "Star",
	early = "Heart",
	special = "Sparkle",
}

-- (questPictures, issue 1718; Derek 2026-12-04: "add better images for quests and remember this game should be
-- completely easy to follow without almost any reading so its easy for kids") Each quest row shows what the quest
-- asks: Model-Agent's six pictures (docs/art/style-guide.md, the quest rows entry) in place of the paw, bow, mud blob,
-- star, heart and sparkles above. A picture that has no upload or will not load keeps the icon above, so a row is
-- never an emoji stand-in. Client only; off by default.
QuestViewRules.PICTURES_FLAG = "questPictures"
local PICTURES: { [string]: string } = {
	wash = "QuestWash", -- a cat in a bath
	bow = "QuestBow", -- a cat with a bow
	dirty = "QuestMuddy", -- a smudged cat and a sponge
	dirt4 = "QuestMuddy",
	threeStars = "QuestStars", -- three stars
	early = "QuestEarly", -- a cat and a clock with time left
	special = "QuestSpecial", -- a cat in a crown
}
QuestViewRules.PICTURES = table.freeze(table.clone(PICTURES))

local function count(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw == math.huge or raw == -math.huge then
		return nil
	end
	return math.max(0, math.floor(raw))
end

-- The server's list, kept only where every field has its type; progress is held between 0 and the goal.
function QuestViewRules.clean(raw: unknown): { Entry }
	local out: { Entry } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, item in raw :: { any } do
		if type(item) == "table" and type(item.id) == "string" and type(item.text) == "string" then
			local goal, progress, coins = count(item.goal), count(item.progress), count(item.coins)
			if goal and goal > 0 and progress and coins then
				table.insert(out, {
					id = item.id,
					text = item.text,
					goal = goal,
					progress = math.min(progress, goal),
					coins = coins,
					weekly = item.weekly == true,
					done = item.done == true,
				})
			end
		end
	end
	return out
end

-- Today's quests and this week's, each in the server's order.
function QuestViewRules.split(entries: { Entry }): ({ Entry }, { Entry })
	local daily: { Entry } = {}
	local weekly: { Entry } = {}
	for _, entry in entries do
		table.insert(if entry.weekly then weekly else daily, entry)
	end
	return daily, weekly
end

function QuestViewRules.icon(id: string): string
	local q = QuestRules.get(id)
	return if q then PawLess.swap(ICONS[q.counts] or "Star", "wash") else "Star" -- (pawLess)
end

-- (questPictures) The Icons name a quest's row draws: the quest's own picture when the switch is `on` and
-- `ready(name)` says that picture can be drawn (it has an upload and has not failed to load), else icon(id).
function QuestViewRules.picture(id: string, on: boolean, ready: (name: string) -> boolean): string
	local q = QuestRules.get(id)
	local own: string? = if on and q then PICTURES[q.counts] else nil
	if own ~= nil and ready(own) then
		return own
	end
	return QuestViewRules.icon(id)
end

function QuestViewRules.progressText(entry: Entry): string
	return `{entry.progress} / {entry.goal}`
end

function QuestViewRules.fill(entry: Entry): number
	return if entry.done then 1 else math.clamp(entry.progress / entry.goal, 0, 1)
end

-- The line beside "This week": how many weekly quests there are to finish for the crate.
function QuestViewRules.weekNote(weekly: { Entry }): string
	if #weekly == 1 then
		return "Finish it for a crate"
	end
	return `Finish all {#weekly} for a crate`
end

-- (questTabs) How long until the week's quests reset (Monday 00:00 UTC, QuestRules.week): "New week in 3d 4h",
-- "New week in 5h 20m" under a day, "New week in 12m" under an hour.
function QuestViewRules.weekLeft(now: number): string
	local nextWeek = (QuestRules.week(now) + 1) * 7 - 3 -- the day number of the next Monday
	local left = math.max(nextWeek * 86400 - now, 0)
	local days, hours, minutes = left // 86400, (left % 86400) // 3600, (left % 3600) // 60
	if days > 0 then
		return `New week in {days}d {hours}h`
	elseif hours > 0 then
		return `New week in {hours}h {minutes}m`
	end
	return `New week in {math.max(minutes, 1)}m`
end

-- (questTabs) The weekly crate's count: "2 of 4 weekly quests done", or all of them once the crate is taken.
function QuestViewRules.crateCount(weekly: { Entry }, taken: boolean): (number, number, string)
	local done = 0
	for _, entry in weekly do
		if entry.done or taken then
			done += 1
		end
	end
	return done, #weekly, `{done} of {#weekly} weekly quests done`
end

-- The weekly crate's line under its title.
function QuestViewRules.crateLine(taken: boolean, name: string?): string
	if taken then
		return "Yours this week! A new one next week."
	end
	-- `name` (crateKinds): "A Garden Crate for finishing every weekly quest"
	return `A {name or "crate"} for finishing every weekly quest`
end

function QuestViewRules.doneCount(weekly: { Entry }): number
	local n = 0
	for _, entry in weekly do
		if entry.done then
			n += 1
		end
	end
	return n
end

-- The HUD tracker (UI/HUD/QuestTracker, issue 1250, switch questTracker): what the small card under the coins shows.
-- Today's quests while any is open; once every daily one is paid, this week's; once those are paid too, one line that
-- reads "Come back tomorrow". Nothing at all while the book has no quests (before it opens at 6:00 of play).
QuestViewRules.TRACKER_FLAG = "questTracker"
QuestViewRules.TRACKER_TODAY = "Today's quests"
QuestViewRules.TRACKER_WEEK = "This week"
QuestViewRules.TRACKER_REST = "Come back tomorrow"

export type Tracker = { mode: "none" | "daily" | "weekly" | "rest", title: string, lines: { Entry } }

local function allDone(list: { Entry }): boolean
	for _, entry in list do
		if not entry.done then
			return false
		end
	end
	return true
end

function QuestViewRules.tracker(entries: { Entry }): Tracker
	local daily, weekly = QuestViewRules.split(entries)
	if #daily == 0 and #weekly == 0 then
		return { mode = "none", title = "", lines = {} }
	end
	if #daily > 0 and not allDone(daily) then
		return { mode = "daily", title = QuestViewRules.TRACKER_TODAY, lines = daily }
	end
	if #weekly > 0 and not allDone(weekly) then
		return { mode = "weekly", title = QuestViewRules.TRACKER_WEEK, lines = weekly }
	end
	return { mode = "rest", title = QuestViewRules.TRACKER_REST, lines = {} }
end

return table.freeze(QuestViewRules)
