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
-- (issue 2605, switch boardUpdates) The game's own updates also come from the repo: one file per update in the folder
-- UPDATES_FOLDER beside this module (src/shared/BoardUpdates/<date>-<key>.luau), each returning
-- { icon, name, date, flag? }. An update with `flag` shows only while that switch is on, so nothing unreleased shows.
-- BoardService adds them to the DataStore's news (withUpdates); a DataStore entry with the same name wins. Every
-- player-facing feature PR adds its one file (library/areas/gameplay/CONTEXT.md).
-- (issue 4928) An update about something that begins at a set moment carries `startsAt`, and `endsAt` when its words
-- stop being true then (Unix seconds, UTC). It is left out before the one and from the other on (inTime), on the clock
-- the caller gives: CatPassRules.now(), so the dev test shift moves it too. The loading screen's line keeps the same
-- times (LoadingTipRules). BoardService looks again the moment one passes (nextChange).
-- (issue 3315, switch boardRead) A news entry may also carry what the readable board shows (BoardReadViewRules):
--   line   one plain sentence on what changed, at most LINE_MAX letters: under the headline on the board
--   more   the fuller words for the Look window, at most MORE_MAX letters (the window falls back to line)
--   pics   up to PICS_MAX of our own icon names: an event's small square pictures
--   small  true for a little fix: the board counts it in its foot line, the window lists it under "Small fixes"
--   last   "YYYY-MM-DD", an event's last day: until it has passed the entry shows its pics, in its place by date.
--          clean keeps up to PINNED_MAX of these past the WINDOW_MAX cut, so an event older than that many updates is
--          still in the Look window
-- A bad extra field is dropped, never the whole entry. The old board (boardRead off) ignores them all.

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
BoardRules.SHOWN_NEWS_FULL = 8 -- (boardUpdates) on the board's screen while no ideas show: two rows of four
BoardRules.UPDATES_FLAG = "boardUpdates"
BoardRules.UPDATES_FOLDER = "BoardUpdates"
BoardRules.SHOWN_IDEAS = 6
BoardRules.WINDOW_MAX = 36 -- (issue 5191) 12 lost headlines on a day with fifteen updates
BoardRules.SMALL_MAX = 12 -- of those at most this many small fixes, so a busy day's fixes push no headline off
BoardRules.NEW_DAYS = 7
BoardRules.TEXT_MAX = 24
BoardRules.LINE_MAX = 60
BoardRules.MORE_MAX = 170
BoardRules.PICS_MAX = 4
BoardRules.PINNED_MAX = 2
BoardRules.NEWS_TITLE = "What's new"
BoardRules.IDEAS_TITLE = "Thank you for your ideas!"
BoardRules.NEW_TAG = "New"
BoardRules.PROMPT_REACH = 10 -- studs
-- (boardLeave, issue 3569) the board window that the Look prompt opened closes once the player is this far from the
-- board's screen: past the prompt's reach with a little room, so standing at its edge does not flicker it shut
BoardRules.LEAVE_FLAG = "boardLeave"
BoardRules.LEAVE_REACH = BoardRules.PROMPT_REACH + 2 -- studs

export type News = {
	icon: string,
	name: string,
	date: string,
	line: string?,
	more: string?,
	pics: { string }?,
	small: boolean?,
	last: string?,
}
export type Idea = { icon: string, name: string }
export type Next = { date: string, icon: string }
export type Board = { news: { News }, ideas: { Idea }, next: Next? }
export type Update = {
	icon: string,
	name: string,
	date: string,
	flag: string?,
	line: string?,
	more: string?,
	pics: { string }?,
	small: boolean?,
	last: string?,
	startsAt: number?,
	endsAt: number?,
}

local DAY = 24 * 3600
local WEEKDAYS = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }

local function text(raw: unknown, max: number?): string?
	if type(raw) ~= "string" then
		return nil
	end
	local trimmed = string.gsub(raw, "^%s+", "")
	trimmed = string.gsub(trimmed, "%s+$", "")
	if trimmed == "" or utf8.len(trimmed) == nil then
		return nil
	end
	if (utf8.len(trimmed) :: number) > (max or BoardRules.TEXT_MAX) then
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

-- (boardRead) Copies the good extra fields of a raw news entry onto `news`; a bad one is left off.
local function extras(news: News, entry: { [string]: any })
	news.line = text(entry.line, BoardRules.LINE_MAX)
	news.more = text(entry.more, BoardRules.MORE_MAX)
	if entry.small == true then
		news.small = true
	end
	if BoardRules.dayOf(entry.last) then
		news.last = entry.last :: string
	end
	if type(entry.pics) == "table" then
		local pics: { string } = {}
		for _, raw in entry.pics :: { any } do
			local pic = iconName(raw)
			if pic and #pics < BoardRules.PICS_MAX then
				table.insert(pics, pic)
			end
		end
		if #pics > 0 then
			news.pics = pics
		end
	end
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

-- Takes the oldest small fixes past SMALL_MAX out of `list`, which is newest first.
local function dropSmall(list: { News })
	local small = 0
	for _, news in list do
		small += if news.small then 1 else 0
	end
	for index = #list, 1, -1 do
		if small > BoardRules.SMALL_MAX and list[index].small then
			table.remove(list, index)
			small -= 1
		end
	end
end

-- The cleaned board from the DataStore's value: bad entries are dropped, at most WINDOW_MAX of each kind, news
-- newest first by date. Anything that is not a board gives an empty one.
function BoardRules.clean(raw: unknown): Board
	local board: Board = { news = {}, ideas = {}, next = nil }
	if type(raw) ~= "table" then
		return board
	end
	local value = raw :: { [string]: any }
	local order: { [News]: number } = {}
	if type(value.news) == "table" then
		for _, entry in value.news :: { any } do
			if type(entry) == "table" then
				local icon, name = iconName(entry.icon), text(entry.name)
				local date = if BoardRules.dayOf(entry.date) then entry.date :: string else nil
				if icon and name and date then
					local news: News = { icon = icon, name = name, date = date }
					extras(news, entry)
					table.insert(board.news, news)
					order[news] = #board.news
				end
			end
		end
	end
	-- newest first; on one day an event (it has a last day) stands over that day's other news (issue 5382: the First
	-- Update under a fix of the same day), and the rest keep the order they came in
	table.sort(board.news, function(a: News, b: News): boolean
		local dayA, dayB = BoardRules.dayOf(a.date) :: number, BoardRules.dayOf(b.date) :: number
		if dayA ~= dayB then
			return dayA > dayB
		end
		if (a.last ~= nil) ~= (b.last ~= nil) then
			return a.last ~= nil
		end
		return order[a] < order[b]
	end)
	dropSmall(board.news)
	-- the oldest go first; an event with a last day is kept past the cut, PINNED_MAX of them at most
	local pinned, index = 0, #board.news
	local over = #board.news - BoardRules.WINDOW_MAX
	while over > 0 and index >= 1 do
		if board.news[index].last ~= nil and pinned < BoardRules.PINNED_MAX then
			pinned += 1
		else
			table.remove(board.news, index)
			over -= 1
		end
		index -= 1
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

-- (issue 4928) Whether `update` may show at `now`: not before its `startsAt`, nor from its `endsAt` on. One with neither
-- always may. With no `now`, or a time that is not a number, a timed update stays hidden: late is better than early.
function BoardRules.inTime(update: { [string]: any }, now: number?): boolean
	local from, to = update.startsAt, update.endsAt
	if from == nil and to == nil then
		return true
	end
	if now == nil then
		return false
	end
	return (from == nil or (type(from) == "number" and now >= from))
		and (to == nil or (type(to) == "number" and now < to))
end

-- The first moment after `now` at which one of `updates` starts or ends, or nil with none ahead.
function BoardRules.nextChange(updates: { unknown }, now: number): number?
	local soonest: number? = nil
	for _, update in updates do
		if type(update) == "table" then
			local entry = update :: { [string]: any }
			for _, key in { "startsAt", "endsAt" } do
				local at = entry[key]
				if type(at) == "number" and at > now and (soonest == nil or at < soonest) then
					soonest = at
				end
			end
		end
	end
	return soonest
end

-- (boardUpdates) The DataStore's value `raw` with the repo's `updates` (the BoardUpdates files' tables, in the order
-- they should show within a day) added after its own news, for clean. An update whose `flag` is not on by
-- `isOn(flag)` is left out, as is one whose `untilFlag` is on (a later switch made it untrue), and so is one whose
-- name the DataStore already has, or one whose time is not `now` (inTime). Ideas and next stay as they are.
function BoardRules.withUpdates(
	raw: unknown,
	updates: { unknown },
	isOn: (flag: string) -> boolean,
	now: number?
): { [string]: any }
	local value: { [string]: any } = if type(raw) == "table" then raw :: { [string]: any } else {}
	local news: { any } = {}
	local names: { [string]: boolean } = {}
	if type(value.news) == "table" then
		for _, entry in value.news :: { any } do
			table.insert(news, entry)
			if type(entry) == "table" and type(entry.name) == "string" then
				names[entry.name] = true
			end
		end
	end
	for _, update in updates do
		if type(update) == "table" then
			local entry = update :: { [string]: any }
			local flag = entry.flag
			local shows = flag == nil or (type(flag) == "string" and isOn(flag))
			local gone = entry.untilFlag -- (issue 4734) the switch that made this update untrue
			shows = shows and not (type(gone) == "string" and isOn(gone))
			shows = shows and BoardRules.inTime(entry, now)
			if shows and type(entry.name) == "string" and not names[entry.name] then
				names[entry.name] = true
				table.insert(news, {
					icon = entry.icon,
					name = entry.name,
					date = entry.date,
					line = entry.line,
					more = entry.more,
					pics = entry.pics,
					small = entry.small,
					last = entry.last,
				})
			end
		end
	end
	return { news = news, ideas = value.ideas, next = value.next }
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

-- (boardLeave) true when a window the Look prompt opened should close: the player stands more than LEAVE_REACH studs
-- from the board's screen. An unknown distance (no character yet) closes nothing.
function BoardRules.walkedAway(distance: number?): boolean
	return distance ~= nil and distance > BoardRules.LEAVE_REACH
end

return table.freeze(BoardRules)
