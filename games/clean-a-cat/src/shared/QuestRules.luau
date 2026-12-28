--!strict
-- QuestRules: the quest book (issue 516; tuning section 11). Two daily quests (three with dailyThree, five with
-- dailyFive) drawn from the pool each day of the player's own calendar (SaveSchema.day) and three weekly quests from Monday 00:00 UTC. Each pays its coins once,
-- as soon as it is done; finishing all three weekly quests gives one normal crate, earned and never sold. Quests count
-- what the player already does with a customer's cat washed by hand: each wash brings its facts (Facts) and every
-- open quest of that kind moves on. A quest whose switch is off (its facts never come) is not drawn.
-- Pure, so tests/specs/QuestRules.spec.luau covers it; QuestService runs it. Behind the LiveFlags switch quests.

local QuestRules = {}

QuestRules.FLAG = "quests"
QuestRules.DAILY_COUNT = 2
-- (issue 1580, Derek 2026-12-03: "try and have only 3 dailies and 3 weeklys") With this switch on a new day draws
-- DAILY_COUNT_THREE daily quests. A day already drawn keeps the quests it has, so a player mid day gets the third
-- from their next day. The weekly quests are three already. The Quests menu's half (the crate at the top) is
-- Design-Agent's, under the same switch.
QuestRules.THREE_FLAG = "dailyThree"
QuestRules.DAILY_COUNT_THREE = 3
-- (switch dailyFive, issue 3780, Derek 2026-12-21: "too much space between today's quests and make it 5 not 3";
-- "weekly being 3 is fine") a day has DAILY_COUNT_FIVE daily quests, drawn from DAILY and DAILY_MORE, so days still
-- differ. Unlike dailyThree, a day already drawn with fewer is topped up at once (its drawn quests and their progress
-- kept), so the player sees five the moment the switch goes on. Wins over dailyThree.
QuestRules.FIVE_FLAG = "dailyFive"
QuestRules.DAILY_COUNT_FIVE = 5
QuestRules.WEEK_CRATE = "normal" -- quest.weeklyCrate
QuestRules.OPEN_AT = 360 -- seconds of play before the book opens (the Quests button at about 6:00 of the first session)
QuestRules.OPEN_ATTRIBUTE = "QuestsOpen" -- Player attribute: true once the book is open (QuestViewRules.OPEN_ATTRIBUTE)

-- What one hand wash of a customer's cat did, by quest kind: 1 when it counts.
export type Facts = { [string]: number }

export type Quest = {
	id: string,
	text: string,
	goal: number,
	coins: number,
	counts: string, -- the Facts key it counts
	flag: string?, -- a switch its facts need; off, the quest is not drawn
}

local function quest(
	id: string,
	text: string,
	goal: number,
	coins: number,
	counts: string,
	flag: string?
): Quest
	return table.freeze({
		id = id,
		text = text,
		goal = goal,
		coins = coins,
		counts = counts,
		flag = flag,
	}) :: Quest
end

-- quest.dailyPool
QuestRules.DAILY = table.freeze({
	quest("wash5", "Wash 5 customer cats", 5, 50, "wash"),
	quest("bow3", "Put a bow on 3 cats", 3, 40, "bow", "bowTiers"),
	quest("dirty2", "Wash 2 cats at dirt level 3 or 4", 2, 60, "dirty", "dirtLevels"),
	quest("stars3x4", "Get 3 stars 4 times", 4, 50, "threeStars", "heartBar"),
	quest("early2", "Take 2 cats early", 2, 40, "early", "heartBar"),
}) :: { Quest }

-- (dailyFive) three more daily quests, in the pool only with that switch on. They count facts every wash already
-- sends (SpaService's washed facts), so no server change beyond the draw.
QuestRules.DAILY_MORE = table.freeze({
	quest("wash10", "Wash 10 customer cats", 10, 90, "wash"),
	quest("special1", "Wash a special visitor's cat", 1, 60, "special", "specialVisitors"),
	quest("dirt4x2", "Wash 2 cats at dirt level 4", 2, 70, "dirt4", "dirtLevels"),
}) :: { Quest }

-- quest.weekly
QuestRules.WEEKLY = table.freeze({
	quest("wStars20", "Get 3 stars on 20 cats", 20, 300, "threeStars", "heartBar"),
	quest("wSpecial2", "Wash 2 special visitors' cats", 2, 300, "special", "specialVisitors"),
	quest("wDirt4x10", "Wash 10 cats at dirt level 4", 10, 300, "dirt4", "dirtLevels"),
}) :: { Quest }

local BY_ID: { [string]: Quest } = {}
for _, list in { QuestRules.DAILY, QuestRules.DAILY_MORE, QuestRules.WEEKLY } do
	for _, q in list do
		BY_ID[q.id] = q
	end
end

function QuestRules.get(id: string): Quest?
	return BY_ID[id]
end

export type Book = {
	tz: number?,
	day: number,
	daily: { string },
	progress: { [string]: number },
	claimed: { [string]: boolean },
	week: number,
	weeklyCrate: boolean,
}

type IsOn = (flag: string) -> boolean

-- The week number at `now` (os.time()), counted from Monday 00:00 UTC.
-- Whether the book is open after `played` seconds of play: from OPEN_AT on, and for good.
function QuestRules.isOpen(played: number): boolean
	return played >= QuestRules.OPEN_AT
end

function QuestRules.week(now: number): number
	return (now // 86400 + 3) // 7 -- 1 January 1970 was a Thursday
end

-- (switch crateKinds, issue 1892) With the Garden and Royal crates in play (crateTypes and crateKinds, the names
-- CrateRules.TYPES_FLAG and KINDS_FLAG hold) the weekly crate is a Garden Crate; else the normal crate it always was.
QuestRules.WEEK_CRATE_KINDS = "garden"
function QuestRules.weekCrate(isOn: IsOn): string
	return if isOn("crateTypes") and isOn("crateKinds")
		then QuestRules.WEEK_CRATE_KINDS
		else QuestRules.WEEK_CRATE
end

-- How many daily quests a new day draws under the switches `isOn`.
function QuestRules.dailyCount(isOn: IsOn): number
	return if isOn(QuestRules.FIVE_FLAG)
		then QuestRules.DAILY_COUNT_FIVE
		elseif isOn(QuestRules.THREE_FLAG) then QuestRules.DAILY_COUNT_THREE
		else QuestRules.DAILY_COUNT
end

local function available(q: Quest, isOn: IsOn): boolean
	return q.flag == nil or isOn(q.flag)
end

-- The weekly quests in play under the switches `isOn`.
function QuestRules.weekly(isOn: IsOn): { Quest }
	local out: { Quest } = {}
	for _, q in QuestRules.WEEKLY do
		if available(q, isOn) then
			table.insert(out, q)
		end
	end
	return out
end

-- The daily quests a day may draw under `isOn`: DAILY, and DAILY_MORE with dailyFive on.
local function dailyPool(isOn: IsOn): { Quest }
	local out: { Quest } = table.clone(QuestRules.DAILY)
	if isOn(QuestRules.FIVE_FLAG) then
		for _, q in QuestRules.DAILY_MORE do
			table.insert(out, q)
		end
	end
	return out
end

-- Draws daily quests into `daily` until it holds dailyCount, never one it holds already.
local function draw(daily: { string }, isOn: IsOn, random: () -> number)
	local pool: { string } = {}
	for _, q in dailyPool(isOn) do
		if available(q, isOn) and table.find(daily, q.id) == nil then
			table.insert(pool, q.id)
		end
	end
	local count = QuestRules.dailyCount(isOn)
	while #daily < count and #pool > 0 do
		local pick = math.clamp(math.floor(random() * #pool) + 1, 1, #pool)
		table.insert(daily, table.remove(pool, pick) :: string)
	end
end

-- Brings `book` to `today` and `week`: a new day draws dailyCount different daily quests (`random` gives 0 to 1)
-- and clears their progress; a new week clears the weekly quests and the crate. True when anything changed.
-- (dailyFive) a day already drawn with fewer than dailyCount is topped up, keeping what it has.
function QuestRules.refresh(
	book: Book,
	today: number,
	week: number,
	isOn: IsOn,
	random: () -> number
): boolean
	local changed = false
	if book.day ~= today then
		book.day = today
		for _, list in { QuestRules.DAILY, QuestRules.DAILY_MORE } do
			for _, q in list do
				book.progress[q.id] = nil
				book.claimed[q.id] = nil
			end
		end
		local daily: { string } = {}
		draw(daily, isOn, random)
		book.daily = daily
		changed = true
	elseif isOn(QuestRules.FIVE_FLAG) and #book.daily < QuestRules.dailyCount(isOn) then
		local before = #book.daily
		draw(book.daily, isOn, random)
		changed = #book.daily > before
	end
	if book.week ~= week then
		book.week = week
		for _, q in QuestRules.WEEKLY do
			book.progress[q.id] = nil
			book.claimed[q.id] = nil
		end
		book.weeklyCrate = false
		changed = true
	end
	return changed
end

-- The quests open in `book` now: today's daily ones, then the weekly ones.
function QuestRules.open(book: Book, isOn: IsOn): { Quest }
	local out: { Quest } = {}
	for _, id in book.daily do
		local q = BY_ID[id]
		if q then
			table.insert(out, q)
		end
	end
	for _, q in QuestRules.weekly(isOn) do
		table.insert(out, q)
	end
	return out
end

-- Counts one wash's `facts` on every open quest and pays the ones it finishes: returns those quests (each paid once,
-- marked claimed) and whether the weekly crate is now earned (once a week, when every weekly quest in play is done).
-- The one notice for one wash's finished quests (and the weekly crate), so a cat that finishes several shows them
-- all at once instead of each toast replacing the last (Sync-Agent's B5). nil when nothing finished.
function QuestRules.noticeText(done: { Quest }, crate: boolean, crateName: string?): string?
	local text: string? = nil
	if #done == 1 then
		text = `Quest done: {done[1].text}! +{done[1].coins} coins`
	elseif #done > 1 then
		local coins = 0
		for _, q in done do
			coins += q.coins
		end
		text = `{#done} quests done! +{coins} coins`
	end
	if crate then
		-- `crateName` (crateKinds): "A Garden Crate is yours"
		local line = `Every weekly quest done! A {crateName or "crate"} is yours`
		text = if text then `{text}. {line}` else line
	end
	return text
end

-- (switch spaSupplies, issue 1615) True when `done`, the quests this wash finished (QuestRules.count), holds the
-- day's last daily: every daily in the book is claimed now and one of them was claimed just now. So it is true once
-- a day, on the wash that finishes the set.
function QuestRules.dailySweep(book: Book, done: { Quest }): boolean
	if #book.daily == 0 then
		return false
	end
	local justNow = false
	for _, q in done do
		justNow = justNow or table.find(book.daily, q.id) ~= nil
	end
	if not justNow then
		return false
	end
	for _, id in book.daily do
		if book.claimed[id] ~= true then
			return false
		end
	end
	return true
end

-- (switch cosmeticCrates, issue 4743) How many of the day's quests bring its Cosmetic Crate: `at`, or all of them on a
-- day with fewer.
function QuestRules.dailyCrateAt(daily: number, at: number): number
	return math.min(at, daily)
end

-- True on the wash that finishes the dailyCrateAt-th daily quest, so once a day however many more there are. `done` is
-- what this wash finished (QuestRules.count).
function QuestRules.dailyCrate(book: Book, done: { Quest }, at: number): boolean
	local need = QuestRules.dailyCrateAt(#book.daily, at)
	local now, justNow = 0, 0
	for _, id in book.daily do
		if book.claimed[id] == true then
			now += 1
		end
	end
	for _, q in done do
		if table.find(book.daily, q.id) then
			justNow += 1
		end
	end
	return justNow > 0 and now >= need and now - justNow < need
end

function QuestRules.count(book: Book, facts: Facts, isOn: IsOn): ({ Quest }, boolean)
	local done: { Quest } = {}
	for _, q in QuestRules.open(book, isOn) do
		local add = facts[q.counts] or 0
		if add > 0 and not book.claimed[q.id] then
			local now = math.min((book.progress[q.id] or 0) + add, q.goal)
			book.progress[q.id] = now
			if now >= q.goal then
				book.claimed[q.id] = true
				table.insert(done, q)
			end
		end
	end
	local weekly = QuestRules.weekly(isOn)
	local crate = false
	if not book.weeklyCrate and #weekly > 0 then
		crate = true
		for _, q in weekly do
			crate = crate and book.claimed[q.id] == true
		end
		if crate then
			book.weeklyCrate = true
		end
	end
	return done, crate
end

-- How many quests turned done between two sends of the Quests remote (`before`, then `after`), for the client's
-- QuestDone moment: only a quest that was in `before` and not done there counts, so the first send of a visit, a new
-- day or a new week plays nothing.
function QuestRules.newlyDone(
	before: { { id: string, done: boolean } },
	after: { { id: string, done: boolean } }
): number
	local open: { [string]: boolean } = {}
	for _, entry in before do
		if not entry.done then
			open[entry.id] = true
		end
	end
	local count = 0
	for _, entry in after do
		if entry.done and open[entry.id] then
			count += 1
		end
	end
	return count
end

return table.freeze(QuestRules)
