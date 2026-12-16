--!strict
-- BoardReadViewRules: what the readable What's new board shows (issue 3315, switch boardRead, off by default).
-- Derek, 2026-12-16: "make the whats new board better and easy to read through without hitting look and the look
-- should just show more details these random bubbles are not that obvious can use more text for this", and "if its
-- like an event can show mini squares of pictures in game on the board".
--
-- The board's screen is 5.4 by 5 studs, so it holds few things if they are to be read from a walk away:
--   face    ROWS updates at most, each a headline, one sentence (line) and its date in words ("Dec 15"). An event
--           (an entry with a last day that has not passed) comes first, one at most, with its small square pictures.
--           Then the newest updates that are not small fixes; small fixes fill a row only when nothing else does.
--           One foot line under them: the next update's day (boardNext), else how many small fixes of the last
--           NEW_DAYS days the rows leave out, else that Look has more, else the thank you for players' ideas.
--   window  every update, the event first, each with its longer words (more, else line), and the small fixes in a
--           list of their own.
-- Pictures are our own icon names; an entry whose picture the device does not know is skipped, and so is an unknown
-- small picture. Pure, so tests/specs/BoardReadViewRules.spec.luau covers it. UI/BoardReadView draws both.
local BoardRules = require(script.Parent:WaitForChild("BoardRules"))

local BoardReadViewRules = {}

BoardReadViewRules.FLAG = "boardRead"
BoardReadViewRules.ROWS = 3
BoardReadViewRules.EVENTS = 1
BoardReadViewRules.SMALL_TITLE = "Small fixes"

export type Row = {
	icon: string,
	name: string,
	line: string?, -- the one sentence under the headline
	more: string?, -- the window's longer words (already fallen back to line)
	date: string, -- in words, "Dec 15"
	fresh: boolean, -- wears the "New" tag
	pics: { string }, -- an event's small pictures, known ones only
	event: boolean, -- pinned first until its last day
}
export type Face = { rows: { Row }, foot: string? }
export type Window = { main: { Row }, small: { Row } }

local DAY = 24 * 3600
local MONTHS =
	{ "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }

-- A date in words, month then day ("Dec 15"); "" for anything that is not a date.
function BoardReadViewRules.dateWords(date: string): string
	if BoardRules.dayOf(date) == nil then
		return ""
	end
	local _, m, d = string.match(date, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	return `{MONTHS[tonumber(m) :: number]} {tonumber(d)}`
end

-- True while `news` is an event still running at `now`: it has a last day and that day has not ended.
function BoardReadViewRules.running(news: BoardRules.News, now: number): boolean
	local last = if news.last then BoardRules.dayOf(news.last) else nil
	return last ~= nil and now < last + DAY
end

local function row(news: BoardRules.News, known: (icon: string) -> boolean, event: boolean): Row
	local pics: { string } = {}
	local given: { string } = news.pics or {}
	for _, pic in given do
		if known(pic) then
			table.insert(pics, pic)
		end
	end
	return {
		icon = news.icon,
		name = news.name,
		line = news.line,
		more = news.more or news.line,
		date = BoardReadViewRules.dateWords(news.date),
		fresh = false,
		pics = pics,
		event = event,
	}
end

-- The known entries of `board` in three lists, each newest first: the running events (EVENTS at most; a further
-- one counts as an ordinary update), the other updates, the small fixes.
local function sorted(
	board: BoardRules.Board,
	now: number,
	known: (icon: string) -> boolean
): ({ BoardRules.News }, { BoardRules.News }, { BoardRules.News })
	local events: { BoardRules.News }, main: { BoardRules.News }, small: { BoardRules.News } =
		{}, {}, {}
	for _, news in board.news do
		if known(news.icon) then
			if news.small then
				table.insert(small, news)
			elseif
				#events < BoardReadViewRules.EVENTS and BoardReadViewRules.running(news, now)
			then
				table.insert(events, news)
			else
				table.insert(main, news)
			end
		end
	end
	return events, main, small
end

local function fixes(count: number): string
	return if count == 1
		then "Plus 1 small fix this week. Look to read it."
		else `Plus {count} small fixes this week. Look to read them.`
end

-- The board's face at `now` (Unix seconds). `nextLine` is BoardRules.nextLine's words while boardNext is on.
function BoardReadViewRules.face(
	board: BoardRules.Board,
	now: number,
	known: (icon: string) -> boolean,
	nextLine: string?
): Face
	local events, main, small = sorted(board, now, known)
	local rows: { Row } = {}
	local newest: BoardRules.News? = nil
	local newestRow: Row? = nil
	local function add(news: BoardRules.News, event: boolean)
		local made = row(news, known, event)
		table.insert(rows, made)
		local day = BoardRules.dayOf(news.date) :: number
		if not event and (newest == nil or day > (BoardRules.dayOf(newest.date) :: number)) then
			newest, newestRow = news, made
		end
	end
	for _, news in events do
		add(news, true)
	end
	local shownSmall = 0
	for _, list in { main, small } do
		for _, news in list do
			if #rows < BoardReadViewRules.ROWS then
				add(news, false)
				if list == small then
					shownSmall += 1
				end
			end
		end
	end
	-- one "New" tag at most, on the newest row that is not the event
	if newest and newestRow and BoardRules.isNew(newest.date, now) then
		newestRow.fresh = true
	end
	local left = 0
	for index, news in small do
		if index > shownSmall and BoardRules.isNew(news.date, now) then
			left += 1
		end
	end
	local foot: string? = nil
	if nextLine then
		foot = `{nextLine}.`
	elseif left > 0 then
		foot = fixes(left)
	elseif #events + #main + #small > #rows then
		foot = "Look to read the older news."
	elseif #BoardRules.shown(board.ideas, 1, known) > 0 then
		foot = "Thank you for your ideas! Look to see them."
	end
	return { rows = rows, foot = foot }
end

-- The Look window's lists at `now`.
function BoardReadViewRules.window(
	board: BoardRules.Board,
	now: number,
	known: (icon: string) -> boolean
): Window
	local events, main, small = sorted(board, now, known)
	local out: Window = { main = {}, small = {} }
	local first = true
	for _, news in events do
		table.insert(out.main, row(news, known, true))
	end
	for _, news in main do
		local made = row(news, known, false)
		made.fresh = first and BoardRules.isNew(news.date, now)
		first = false
		table.insert(out.main, made)
	end
	for _, news in small do
		table.insert(out.small, row(news, known, false))
	end
	return out
end

return table.freeze(BoardReadViewRules)
