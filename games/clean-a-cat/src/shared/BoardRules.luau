--!strict
-- BoardRules: the street board, "What's new" and "Thank you" for players' ideas (issue 1767 with 1809; Design-Agent's
-- spec street-board.md, 2026-12-08), behind the switch streetBoard, off by default. Derek, 2026-12-04: "can also add
-- a thank you for ideas/update board outside the spa's in the streets".
--
-- One board on the street (CleanACat_Prop_IdeasBoard at the street model's IdeasBoardSpot), the same for the whole
-- server. Its words are ours, written by the team with tools/opencloud/board.sh into the DataStore entry
-- STORE / KEY; BoardService reads it when the server starts and each READ_SECONDS, cleans it here and mirrors it into
-- the ReplicatedStorage attribute ATTRIBUTE as JSON; devices draw it (BoardController).
--   news   the updates, newest first: { icon, name, date ("2026-12-08") }. The board shows the newest SHOWN_NEWS, the
--          newest with a "New" tag for NEW_DAYS days; the window shows up to WINDOW_MAX
--   ideas  players' ideas that shipped: { icon, name }. The board shows SHOWN_IDEAS. No player name or id is ever kept
--          here or sent to a device (the boardNames part of the spec waits for the feedback window's yes)
--   next   (switch boardNext, after launch) { date, icon }: a calendar picture, "New on Sat" and a peek picture, hidden
--          once the date has passed. No countdown.
-- A picture is the name of one of our own icons (Icons.IMAGES), never a raw asset id: devices skip a name they do not
-- know. Text is at most TEXT_MAX letters. Pure, so tests/specs/BoardRules.spec.luau covers it.

local BoardRules = {}

BoardRules.FLAG = "streetBoard"
BoardRules.NEXT_FLAG = "boardNext"
BoardRules.STORE = "Board_v1"
BoardRules.KEY = "board"
BoardRules.ATTRIBUTE = "StreetBoard"
BoardRules.ASSET = "CleanACat_Prop_IdeasBoard"
BoardRules.SPOT = "IdeasBoardSpot" -- an Attachment inside the street model (Model-Agent's, PR 2036), the board's front facing its front
BoardRules.MODEL_NAME = "IdeasBoard"
BoardRules.SCREEN = "Screen" -- the part that takes the board's SurfaceGui
BoardRules.WINDOW = "Board"
BoardRules.READ_SECONDS = 600
BoardRules.SHOWN_NEWS = 3
BoardRules.SHOWN_IDEAS = 6
BoardRules.WINDOW_MAX = 12
BoardRules.NEW_DAYS = 7
BoardRules.TEXT_MAX = 24
BoardRules.NEWS_TITLE = "What's new"
BoardRules.IDEAS_TITLE = "Thank you for your ideas!"
BoardRules.NEW_TAG = "New"
BoardRules.PROMPT_REACH = 10 -- studs

export type News = { icon: string, name: string, date: string }
export type Idea = { icon: string, name: string }
export type Next = { date: string, icon: string }
export type Board = { news: { News }, ideas: { Idea }, next: Next? }

local DAY = 24 * 3600
local WEEKDAYS = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }

local function text(raw: unknown): string?
	if type(raw) ~= "string" then
		return nil
	end
	local trimmed = string.gsub(raw, "^%s+", "")
	trimmed = string.gsub(trimmed, "%s+$", "")
	if trimmed == "" or utf8.len(trimmed) == nil then
		return nil
	end
	if (utf8.len(trimmed) :: number) > BoardRules.TEXT_MAX then
		return nil
	end
	return trimmed
end

local function iconName(raw: unknown): string?
	if type(raw) ~= "string" or not string.match(raw, "^[A-Za-z][A-Za-z0-9]*$") or #raw > 48 then
		return nil
	end
	return raw
end

-- Unix seconds at 00:00 UTC of a "YYYY-MM-DD" date, or nil for anything else.
function BoardRules.dayOf(raw: unknown): number?
	if type(raw) ~= "string" then
		return nil
	end
	local y, m, d = string.match(raw, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if y == nil then
		return nil
	end
	local year, month, day = tonumber(y) :: number, tonumber(m) :: number, tonumber(d) :: number
	if month < 1 or month > 12 or day < 1 or day > 31 then
		return nil
	end
	-- days from 1970-01-01 (Howard Hinnant's days_from_civil)
	local yy = if month <= 2 then year - 1 else year
	local era = math.floor(yy / 400)
	local yoe = yy - era * 400
	local mp = (month + 9) % 12
	local doy = math.floor((153 * mp + 2) / 5) + day - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return (era * 146097 + doe - 719468) * DAY
end

-- The cleaned board from the DataStore's value: bad entries are dropped, at most WINDOW_MAX of each kind, news
-- newest first by date. Anything that is not a board gives an empty one.
function BoardRules.clean(raw: unknown): Board
	local board: Board = { news = {}, ideas = {}, next = nil }
	if type(raw) ~= "table" then
		return board
	end
	local value = raw :: { [string]: any }
	if type(value.news) == "table" then
		for _, entry in value.news :: { any } do
			if type(entry) == "table" then
				local icon, name = iconName(entry.icon), text(entry.name)
				local date = if BoardRules.dayOf(entry.date) then entry.date :: string else nil
				if icon and name and date then
					table.insert(board.news, { icon = icon, name = name, date = date })
				end
			end
		end
	end
	table.sort(board.news, function(a: News, b: News): boolean
		return (BoardRules.dayOf(a.date) :: number) > (BoardRules.dayOf(b.date) :: number)
	end)
	while #board.news > BoardRules.WINDOW_MAX do
		table.remove(board.news)
	end
	if type(value.ideas) == "table" then
		for _, entry in value.ideas :: { any } do
			if type(entry) == "table" and #board.ideas < BoardRules.WINDOW_MAX then
				local icon, name = iconName(entry.icon), text(entry.name)
				if icon and name then
					-- only the picture and the words: a name or id in the entry is never passed on
					table.insert(board.ideas, { icon = icon, name = name })
				end
			end
		end
	end
	if type(value.next) == "table" then
		local icon = iconName(value.next.icon)
		if icon and BoardRules.dayOf(value.next.date) then
			board.next = { date = value.next.date :: string, icon = icon }
		end
	end
	return board
end

-- The first `count` entries of a list whose picture `known(icon)` accepts (devices pass Icons.IMAGES's check).
function BoardRules.shown<T>(list: { T }, count: number, known: (icon: string) -> boolean): { T }
	local out: { T } = {}
	for _, entry in list do
		if #out >= count then
			break
		end
		if known((entry :: any).icon) then
			table.insert(out, entry)
		end
	end
	return out
end

-- True while a news entry dated `date` is less than NEW_DAYS days old at `now` (Unix seconds).
function BoardRules.isNew(date: string, now: number): boolean
	local day = BoardRules.dayOf(date)
	return day ~= nil and now >= day and now < day + BoardRules.NEW_DAYS * DAY
end

-- A date as digits only, month/day ("12/8"), so it reads without words.
function BoardRules.dateText(date: string): string
	local _, m, d = string.match(date, "^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if m == nil then
		return ""
	end
	return `{tonumber(m)}/{tonumber(d)}`
end

-- (boardNext) the next update's line, "New on Sat", or nil once its day has passed or with no entry.
function BoardRules.nextLine(next: Next?, now: number): string?
	if next == nil then
		return nil
	end
	local day = BoardRules.dayOf(next.date)
	if day == nil or now >= day + DAY then
		return nil
	end
	local weekday = WEEKDAYS[(math.floor(day / DAY) + 4) % 7 + 1] -- 1970-01-01 was a Thursday
	return `New on {weekday}`
end

return table.freeze(BoardRules)
