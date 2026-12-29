--!strict
-- QuestCardViewRules (issue 4750, switch questCards): the Quests window laid out like Derek's picture (2026-12-27:
-- "make our quest system format like this"): Daily and Weekly side by side, each with the time to its reset, and every
-- quest one coloured card. This holds its words, times, colours and the choice between two columns and tabs; the
-- pieces are drawn by UI/QuestCards, the window by UI/QuestBook. Pure, so
-- tests/specs/QuestCardViewRules.spec.luau covers it.
local QuestRules = require(script.Parent:WaitForChild("QuestRules"))
local QuestViewRules = require(script.Parent:WaitForChild("QuestViewRules"))

local QuestCardViewRules = {}

QuestCardViewRules.FLAG = "questCards"
QuestCardViewRules.QUESTS = "Quests" -- the tab that holds both columns
QuestCardViewRules.DAILY = "Daily"
QuestCardViewRules.WEEKLY = "Weekly"
QuestCardViewRules.DONE = "Done!"
QuestCardViewRules.DAILY_NEXT = "New quests in" -- before the time, where one list shows at a time
QuestCardViewRules.WEEKLY_NEXT = "New week in"
QuestCardViewRules.SOON = "New soon" -- at zero, until the server sends the new quests (it looks once a minute)
QuestCardViewRules.CRATE = "Weekly crate"
QuestCardViewRules.DAILY_CRATE = "Daily crate" -- (cosmeticCrates) over the day's quests
QuestCardViewRules.TOMORROW = "Tomorrow" -- with no time from the server (an older build)

local DAY = 86400

-- A quest's words on its card: short enough for one line of half a phone's window, and still exact. A quest with no
-- short words of its own keeps the server's.
local SHORT: { [string]: string } = {
	dirty2 = "Wash 2 cats at dirt 3+",
	dirt4x2 = "Wash 2 cats at dirt 4",
	special1 = "Wash 1 special cat",
	wSpecial2 = "Wash 2 special cats",
	wDirt4x10 = "Wash 10 cats at dirt 4",
}

function QuestCardViewRules.say(id: string, text: string): string
	return SHORT[id] or text
end

-- Every line a card may have to hold, for measuring the room a column needs.
function QuestCardViewRules.lines(): { string }
	local out = { QuestCardViewRules.CRATE, QuestCardViewRules.DAILY_CRATE }
	for _, list in { QuestRules.DAILY, QuestRules.DAILY_MORE, QuestRules.WEEKLY } do
		for _, q in list do
			table.insert(out, QuestCardViewRules.say(q.id, q.text))
		end
	end
	return out
end

-- How big a quest is, by the coins it pays: the card's colour (easy pale, then gold, blue and red).
export type Size = "easy" | "gold" | "blue" | "red"
local GOLD_FROM, BLUE_FROM, RED_FROM = 60, 90, 200

function QuestCardViewRules.size(coins: number): Size
	if coins >= RED_FROM then
		return "red"
	elseif coins >= BLUE_FROM then
		return "blue"
	elseif coins >= GOLD_FROM then
		return "gold"
	end
	return "easy"
end

-- (switch questRarity, issue 5172, Derek 2026-12-29: "sort quests by legendary rarity ones / higher rarity quests at
-- top") One list's quests by their card's colour: red, then gold (the game's Legendary colour), blue (Rare) and easy.
-- One colour goes by coins, then in the server's order. A finished quest keeps its place, so no card jumps.
QuestCardViewRules.RARITY_FLAG = "questRarity"
local RANK: { [Size]: number } = { red = 4, gold = 3, blue = 2, easy = 1 }

function QuestCardViewRules.byRarity(list: { QuestViewRules.Entry }): { QuestViewRules.Entry }
	local place: { [QuestViewRules.Entry]: number } = {}
	for index, entry in list do
		place[entry] = index
	end
	local out = table.clone(list)
	table.sort(out, function(a, b)
		local rankA = RANK[QuestCardViewRules.size(a.coins)]
		local rankB = RANK[QuestCardViewRules.size(b.coins)]
		if rankA ~= rankB then
			return rankA > rankB
		elseif a.coins ~= b.coins then
			return a.coins > b.coins
		end
		return place[a] < place[b]
	end)
	return out
end

-- Coins with commas: "20,000".
function QuestCardViewRules.amount(coins: number): string
	local text = tostring(math.floor(coins))
	local out = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function QuestCardViewRules.count(progress: number, goal: number): string
	return `{progress}/{goal}`
end

-- Under the weekly crate's bar: "1/3 weekly quests".
function QuestCardViewRules.crateCount(done: number, total: number): string
	return `{done}/{total} weekly quests`
end

-- (cosmeticCrates) Under the daily crate's bar: "1/3 daily quests".
function QuestCardViewRules.dailyCrateCount(done: number, total: number): string
	return `{done}/{total} daily quests`
end

-- When the week's quests reset (os.time()): the next Monday 00:00 UTC, as QuestRules.week counts.
function QuestCardViewRules.weekEnds(now: number): number
	return ((QuestRules.week(now) + 1) * 7 - 3) * DAY
end

-- When the day of a player `tz` whole hours ahead of UTC ends (os.time()), as SaveSchema.day counts.
function QuestCardViewRules.dayEnds(now: number, tz: number): number
	local ahead = tz * 3600
	return ((now + ahead) // DAY + 1) * DAY - ahead
end

-- The reset time the server sent, or nil when it is no such time (an older server sends none).
function QuestCardViewRules.cleanEnds(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 or raw >= 1e11 then
		return nil
	end
	return math.floor(raw)
end

-- The time left to `ends`: "3d 4h" from a day up, "23:55:07" under one, nil once it has passed.
function QuestCardViewRules.left(ends: number, now: number): string?
	local s = math.ceil(ends - now)
	if s <= 0 then
		return nil
	end
	if s >= DAY then
		return `{s // DAY}d {s % DAY // 3600}h`
	end
	return string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60)
end

-- How wide the window is and whether it shows two columns: `wish` wide, wider when a column needs it (each `least`,
-- with `around` px of edges and gaps in all), never past `most`. With no room for two it is one list with a Daily and a
-- Weekly tab.
function QuestCardViewRules.width(
	wish: number,
	least: number,
	around: number,
	most: number
): (number, boolean)
	local need = 2 * least + around
	if need > most then
		return math.min(wish, most), false
	end
	return math.min(math.max(wish, need), most), true
end

return table.freeze(QuestCardViewRules)
