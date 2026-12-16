--!strict
-- LeaderboardRules: the three leaderboards on Bubble Square (issue 2049; spec docs/design/clean-a-cat/features/
-- town-map.md, section Leaderboards), behind the switch townBoards, off by default, and only where the board's model
-- stands (TownPropRules: the ring placed, townRing).
--
-- Boards: Washers (cats washed by hand), Collectors (Cat Index entries found) and Best spa (coins a minute at the
-- spa's best), each all time and this week (the week starts Monday 00:00 UTC). Top 10 by display name; the player's
-- own place shows at the foot ("You: 48th"); the all time leader of any board wears a small gold crown.
--
-- Server (LeaderboardService) keeps them in OrderedDataStores keyed by user id (never shown): it writes a player's
-- changes at most once each WRITE_SECONDS and reads each board's top READ_TOP every READ_SECONDS. What it read goes to
-- every device as JSON in the ReplicatedStorage attribute ATTRIBUTE (names and scores, and since issue 2883 user ids
-- for the faces, never shown as text); a player's own places go in their Player attribute PLACES_ATTRIBUTE.
-- LeaderboardController draws them. No remote: devices only read.
-- Pure, so tests/specs/LeaderboardRules.spec.luau covers it.
--
-- (issue 3319, switch playBoard, needs townBoards; Derek 2026-12-16: "missing leaderboard for playtime maybe swap
-- washers to be playtime instead") A fourth board, Playtime (minutes played), takes the Washers board's screen while
-- the switch is on: "Top Players", a clock, times like "12h 30m". All time is the save's play time, so the hours a
-- player already has count from the first minute; this week adds the minutes played since the switch came on. The
-- server alone counts the time (LeaderboardService: its own clock, no remote). Washers keeps counting behind it, so
-- the switch can go back off with nothing lost. Off: no Playtime store is read or written.
local Wallet = require(script.Parent:WaitForChild("Wallet"))

local LeaderboardRules = {}

LeaderboardRules.FLAG = "townBoards"
LeaderboardRules.PLAY_FLAG = "playBoard" -- LiveFlagSwitches/playBoard.luau (issue 3319)
LeaderboardRules.ATTRIBUTE = "TownBoards" -- ReplicatedStorage: JSON of Tops
LeaderboardRules.PLACES_ATTRIBUTE = "TownBoardPlaces" -- Player: JSON of Places
LeaderboardRules.CROWN_ATTRIBUTE = "TownBoardCrown" -- Player: true while they lead an all time board

-- Where the boards stand: TownMapService's copy of the row in Workspace.SpaPlots.Town.Stations (Model-Agent's
-- CleanACat_Prop_Leaderboards, three boards, or with topSupporters on CleanACat_Prop_LeaderboardsWide, four; PR 2414).
-- Each board is a child Model with the attributes Board (1 to 4, left to right as you face the row) and Ranks (what
-- it shows: a board key below, or "Supporters" for SupporterRules' board 4); its screen is the Part "Screen" inside
-- it, front -Z. BOARDS are in screen order: Board1 (Washers) stands on the left as you face the boards.
LeaderboardRules.MODEL_NAME = "TownLeaderboards"
LeaderboardRules.RANKS_ATTRIBUTE = "Ranks"
LeaderboardRules.SCREEN = "Screen"

LeaderboardRules.WRITE_SECONDS = 60 -- a player's scores are written at most once a minute
LeaderboardRules.READ_SECONDS = 120 -- the tops are read every 2 minutes
LeaderboardRules.SHOWN = 10 -- names on a board
LeaderboardRules.READ_TOP = 100 -- read for the own place; a place further down shows as "100+"
LeaderboardRules.STORE_PREFIX = "CleanACat_Board_v1_"

-- The placed row in the town `town` (Workspace.SpaPlots.Town), nil when it does not stand or has not streamed in.
function LeaderboardRules.rowIn(town: Instance?, stationsFolder: string): Instance?
	local stations = if town then town:FindFirstChild(stationsFolder) else nil
	return if stations then stations:FindFirstChild(LeaderboardRules.MODEL_NAME) else nil
end

-- The Screen part of the board on `row` whose Ranks attribute is `ranks`, nil when the row has no such board (the
-- three board row has no "Supporters") or it has not streamed in yet. Found by attribute, so both rows work.
function LeaderboardRules.screenIn(row: Instance?, ranks: string): BasePart?
	if row == nil then
		return nil
	end
	for _, board in row:GetChildren() do
		if board:GetAttribute(LeaderboardRules.RANKS_ATTRIBUTE) ~= ranks then
			continue
		end
		local screen = board:FindFirstChild(LeaderboardRules.SCREEN, true)
		if screen and screen:IsA("BasePart") then
			return screen :: BasePart
		end
	end
	return nil
end

-- The best spa's rate: spa earnings only (EARNINGS: the economy events Telemetry.onEconomy hears), summed over the
-- last RATE_WINDOW seconds in RATE_SAMPLE steps, as coins a minute. Rewards (tip jar collects, hotel stays, codes,
-- check-in, quests, CatPass, which is partly bought with Robux) are not spa earnings, so none of them can set a
-- record. A full window is needed, so the first seconds of a visit are not a minute's pay.
LeaderboardRules.RATE_SAMPLE = 10
LeaderboardRules.RATE_WINDOW = 300
-- Coin sources that count as spa earnings, by sku: a hand wash's pay and tip (SpaService, "wash_pay") and a helper's
-- wash ("Worker<id>", WorkerService). Anything else, a reward or a refund, does not count.
LeaderboardRules.EARN_SKUS = table.freeze({ wash_pay = true }) :: { [string]: boolean }
LeaderboardRules.EARN_PREFIXES = table.freeze({ "Worker" }) :: { string }

-- Whether an economy event (Telemetry.onEconomy) is spa earnings for the Best spa board.
function LeaderboardRules.isEarning(currency: string, flow: string, sku: string): boolean
	if currency ~= "coins" or flow ~= "source" then
		return false
	end
	if LeaderboardRules.EARN_SKUS[sku] then
		return true
	end
	for _, prefix in LeaderboardRules.EARN_PREFIXES do
		if sku:sub(1, #prefix) == prefix and sku ~= prefix then
			return true
		end
	end
	return false
end

export type Kind = "add" | "set" | "max"
-- add: the store keeps a running total (IncrementAsync by what changed); set: the save says the value (collectors,
-- all time); max: the store keeps the highest (UpdateAsync).
-- time (issue 3319): the score is minutes played, shown as a time (playText). writeSeconds: the least seconds
-- between two writes of this board for one player, where a score changes every minute (nil: WRITE_SECONDS alone).
export type Board = {
	key: string,
	picture: string, -- HUD Icons name
	allKind: Kind,
	weekKind: Kind,
	time: boolean?,
	writeSeconds: number?,
}

local function board(key: string, picture: string, allKind: Kind, weekKind: Kind): Board
	return { key = key, picture = picture, allKind = allKind, weekKind = weekKind }
end

-- (issue 3319) The Playtime board: it has no screen of its own, it takes PLAY_TAKES' while PLAY_FLAG is on.
LeaderboardRules.PLAY = "Playtime"
LeaderboardRules.PLAY_TAKES = "Washers"
-- A playing player's minutes change every minute. Written each WRITE_SECONDS, that alone would use the whole
-- OrderedDataStore write budget (about 5 a minute plus 2 a player), so this board writes each 5 minutes and on leave.
LeaderboardRules.PLAY_WRITE_SECONDS = 300
local PLAYTIME: Board = {
	key = LeaderboardRules.PLAY,
	picture = "Clock",
	allKind = "set",
	weekKind = "add",
	time = true,
	writeSeconds = LeaderboardRules.PLAY_WRITE_SECONDS,
}

-- Every board. The first three have a screen of their own, in screen order; Playtime is last.
LeaderboardRules.BOARDS = table.freeze({
	board("Washers", "Sponge", "add", "add"),
	board("Collectors", "Index", "set", "add"),
	board("BestSpa", "Shop", "max", "max"),
	PLAYTIME,
}) :: { Board }

-- (issue 3343) The Top Players look for the board itself: the model PLAY_LAYER_ASSET (a name plate that says PLAYERS
-- and a clock over the sponge crest; assets/clean-a-cat/blender/leaderboard_play.py) stands on the PLAY_TAKES board
-- while PLAY_FLAG is on, as PLAY_LAYER_NAME in the town model beside the Stations folder (not inside the row, so
-- nothing that reads the row's parts or screens finds it). The model is built in the three board row's frame; its
-- BOARD_AT_ATTRIBUTE (Vector3) is that board's own pivot there, so one model fits both rows (layerPivot).
LeaderboardRules.PLAY_LAYER_ASSET = "CleanACat_Prop_LeaderboardsPlay"
LeaderboardRules.PLAY_LAYER_NAME = "TownLeaderboardsPlay"
LeaderboardRules.BOARD_AT_ATTRIBUTE = "BoardAt"

-- (issue 3343) The board Model on `row` whose Ranks attribute is `ranks`, nil when the row has none or it is not there.
function LeaderboardRules.boardIn(row: Instance?, ranks: string): Model?
	if row == nil then
		return nil
	end
	for _, entry in row:GetChildren() do
		if entry:IsA("Model") and entry:GetAttribute(LeaderboardRules.RANKS_ATTRIBUTE) == ranks then
			return entry :: Model
		end
	end
	return nil
end

-- (issue 3343) Where the layer's pivot goes so that its board lands on a board whose pivot is `boardPivot`.
function LeaderboardRules.layerPivot(boardPivot: CFrame, boardAt: Vector3): CFrame
	return boardPivot * CFrame.new(-boardAt)
end

-- (issue 3319) The boards the server keeps: Playtime only while its switch is on. Washers is kept either way.
function LeaderboardRules.tracked(playOn: boolean): { Board }
	local out: { Board } = {}
	for _, entry in LeaderboardRules.BOARDS do
		if entry.key ~= LeaderboardRules.PLAY or playOn then
			table.insert(out, entry)
		end
	end
	return out
end

-- (issue 3319) The board a screen shows: `entry` is the board the screen was built for (its model's Ranks). With
-- the switch on the Washers screen shows Playtime. nil: this board has no screen (Playtime itself).
function LeaderboardRules.shownOn(entry: Board, playOn: boolean): Board?
	if entry.key == LeaderboardRules.PLAY then
		return nil
	end
	if playOn and entry.key == LeaderboardRules.PLAY_TAKES then
		return PLAYTIME
	end
	return entry
end

-- (issue 3319) Whether a board is on a screen now: only those give a crown.
function LeaderboardRules.onScreen(entry: Board, playOn: boolean): boolean
	if entry.key == LeaderboardRules.PLAY then
		return playOn
	end
	return not (playOn and entry.key == LeaderboardRules.PLAY_TAKES)
end

-- (issue 3319) Whether one board of a player may be written now: a board with writeSeconds waits that long since
-- its own last write (`last`), unless forced (on leave, at the week's turn, on server close).
function LeaderboardRules.boardDue(
	entry: Board,
	last: number,
	now: number,
	force: boolean?
): boolean
	local wait = entry.writeSeconds
	return force == true or wait == nil or now - last >= wait
end

-- (issue 3319) Whole minutes in `seconds` of play; anything that is not a clean number is 0.
function LeaderboardRules.minutes(seconds: unknown): number
	if type(seconds) ~= "number" or seconds ~= seconds or seconds < 0 or seconds == math.huge then
		return 0
	end
	return math.floor(seconds / 60)
end

-- (issue 3319) Takes the whole minutes out of `carry` seconds: the minutes, and the seconds left over.
function LeaderboardRules.takeMinutes(carry: number): (number, number)
	local whole = LeaderboardRules.minutes(carry)
	return whole, math.max(carry, 0) - whole * 60
end

-- (issue 3319) Minutes played as a child reads a time: "45m", "12h 30m", "12h" on the hour, and from 100 hours
-- hours alone, "1,234h".
function LeaderboardRules.playText(minutes: number): string
	local whole = math.max(0, math.floor(minutes))
	local hours, rest = whole // 60, whole % 60
	if hours == 0 then
		return `{rest}m`
	end
	if hours >= 100 then
		return `{Wallet.format(hours)}h`
	end
	if rest == 0 then
		return `{hours}h`
	end
	return `{hours}h {rest}m`
end

LeaderboardRules.PERIODS = table.freeze({ "all", "week" }) :: { string }

export type Row = { name: string, score: number, id: number? } -- id: the user id, for the face (issue 2883)
export type Tops = { [string]: { [string]: { Row } } } -- board key -> period -> rows, best first
export type Place = { place: number?, score: number } -- place nil: not in the top READ_TOP
export type Places = { [string]: { [string]: Place } }

local DAY = 86400
local WEEK = 7 * DAY
local FIRST_MONDAY = 4 * DAY -- 1970-01-05 00:00 UTC, the first Monday after the epoch (a Thursday)

-- The week number of `now` (os.time, UTC), Monday to Sunday.
function LeaderboardRules.week(now: number): number
	return (math.floor(now) - FIRST_MONDAY) // WEEK
end

-- The OrderedDataStore name of a board's period ("all" or "week") in the week `week`.
function LeaderboardRules.storeName(board: string, period: string, week: number): string
	if period == "week" then
		return `{LeaderboardRules.STORE_PREFIX}{board}_w{week}`
	end
	return `{LeaderboardRules.STORE_PREFIX}{board}_all`
end

-- Cat Index entries found: coats with any stamp.
function LeaderboardRules.found(index: { [string]: { washed: boolean, resident: boolean } }): number
	local n = 0
	for _, entry in index do
		if entry.washed or entry.resident then
			n += 1
		end
	end
	return n
end

-- A write is due when something changed and the last write was WRITE_SECONDS ago or more (or forced on leave).
function LeaderboardRules.writeDue(
	lastWrite: number,
	now: number,
	changed: boolean,
	force: boolean?
): boolean
	if not changed then
		return false
	end
	return force == true or now - lastWrite >= LeaderboardRules.WRITE_SECONDS
end

-- Coins a minute from `rises` (the spa earnings in each sample, newest last): the sum of the last window's samples
-- over its minutes, rounded down. 0 until a full window is in.
function LeaderboardRules.rate(rises: { number }): number
	local need = LeaderboardRules.RATE_WINDOW // LeaderboardRules.RATE_SAMPLE
	if #rises < need then
		return 0
	end
	local sum = 0
	for i = #rises - need + 1, #rises do
		sum += math.max(rises[i], 0)
	end
	return math.floor(sum / (LeaderboardRules.RATE_WINDOW / 60))
end

-- Adds one sample's earnings and keeps only a window's worth.
function LeaderboardRules.pushRise(rises: { number }, rise: number)
	table.insert(rises, math.max(rise, 0))
	local need = LeaderboardRules.RATE_WINDOW // LeaderboardRules.RATE_SAMPLE
	while #rises > need do
		table.remove(rises, 1)
	end
end

-- A clean score for a store: a whole number from 0 up. Anything else is 0.
function LeaderboardRules.clean(value: unknown): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return math.floor(value)
end

-- The place of `userId` in a sorted page of { key, value } (best first), or nil.
function LeaderboardRules.placeIn(page: { { key: string, value: number } }, userId: number): number?
	local key = tostring(userId)
	for i, entry in page do
		if entry.key == key then
			return i
		end
	end
	return nil
end

-- 1 -> "1st", 2 -> "2nd", 11 -> "11th", 23 -> "23rd".
function LeaderboardRules.ordinal(n: number): string
	local tens = n % 100
	if tens >= 11 and tens <= 13 then
		return `{n}th`
	end
	local last = n % 10
	local suffix = if last == 1
		then "st"
		elseif last == 2 then "nd"
		elseif last == 3 then "rd"
		else "th"
	return `{n}{suffix}`
end

-- The foot line: "You: 48th", "You: 100+" with a score, or "You" with none yet.
function LeaderboardRules.footText(place: Place?): string
	if place == nil or place.score <= 0 then
		return "You"
	end
	if place.place == nil then
		return `You: {LeaderboardRules.READ_TOP}+`
	end
	return `You: {LeaderboardRules.ordinal(place.place :: number)}`
end

-- (issue 2883, switch boardLook) The foot of the clean look, the Catch a Cat Cafe way: "You: #3", "You: #100+", or
-- "You" with no score yet.
function LeaderboardRules.footShort(place: Place?): string
	if place == nil or place.score <= 0 then
		return "You"
	end
	if place.place == nil then
		return `You: #{LeaderboardRules.READ_TOP}+`
	end
	return `You: #{place.place}`
end

-- The user ids that lead an all time board, from the first entry of each board's all time page.
function LeaderboardRules.leaders(firsts: { [string]: string? }): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, key in firsts do
		if key ~= nil then
			out[key] = true
		end
	end
	return out
end

-- A tops table from a decoded attribute: only known boards and periods, at most SHOWN rows, each with a string name
-- of at most 40 characters and a clean score. Anything else is dropped, so a bad attribute draws empty boards.
function LeaderboardRules.decodeTops(raw: unknown): Tops
	local out: Tops = {}
	for _, board in LeaderboardRules.BOARDS do
		out[board.key] = {}
		for _, period in LeaderboardRules.PERIODS do
			out[board.key][period] = {}
		end
	end
	if type(raw) ~= "table" then
		return out
	end
	for _, board in LeaderboardRules.BOARDS do
		local byPeriod: unknown = (raw :: any)[board.key]
		if type(byPeriod) == "table" then
			for _, period in LeaderboardRules.PERIODS do
				local rows: unknown = (byPeriod :: any)[period]
				if type(rows) == "table" then
					for i = 1, LeaderboardRules.SHOWN do
						local row: unknown = (rows :: any)[i]
						if type(row) ~= "table" then
							break
						end
						local name: unknown = (row :: any).name
						local id: unknown = (row :: any).id
						if type(name) == "string" then
							table.insert(out[board.key][period], {
								name = name:sub(1, 40),
								score = LeaderboardRules.clean((row :: any).score),
								id = if type(id) == "number"
										and id >= 1
										and id == math.floor(id)
									then id
									else nil,
							})
						end
					end
				end
			end
		end
	end
	return out
end

-- A places table from a decoded attribute, as decodeTops.
function LeaderboardRules.decodePlaces(raw: unknown): Places
	local out: Places = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, board in LeaderboardRules.BOARDS do
		local byPeriod: unknown = (raw :: any)[board.key]
		if type(byPeriod) == "table" then
			out[board.key] = {}
			for _, period in LeaderboardRules.PERIODS do
				local entry: unknown = (byPeriod :: any)[period]
				if type(entry) == "table" then
					local place: unknown = (entry :: any).place
					out[board.key][period] = {
						place = if type(place) == "number" and place >= 1
							then math.floor(place)
							else nil,
						score = LeaderboardRules.clean((entry :: any).score),
					}
				end
			end
		end
	end
	return out
end

-- (issue 2322, Derek 2026-12-08: "the leaderboards are not clear at all as to what they're for") What each screen
-- says, the Catch a Cat Cafe way: a big title in words, the board's own picture (the one its crest shows: the
-- sponge, the Index book, the spa front), and one short line a child can read for the tab shown. Rows are rank, face,
-- name and number with the board's small unit picture; the top 3 wear crowns; the player's own place is pinned at
-- the foot. Drawn by UI/BoardScreen; LeaderboardController puts it on each board's Screen.
export type Words = { title: string, all: string, week: string, unit: string }
LeaderboardRules.WORDS = table.freeze({
	Washers = table.freeze({
		title = "Top Washers",
		all = "Most cats washed",
		week = "Most cats washed this week",
		unit = "Sponge",
	}),
	Collectors = table.freeze({
		title = "Top Collectors",
		all = "Most cats found",
		week = "Most new cats this week",
		unit = "Index",
	}),
	BestSpa = table.freeze({
		title = "Busiest Spa",
		all = "Most coins a minute",
		week = "Most coins a minute this week",
		unit = "Coins",
	}),
	Playtime = table.freeze({
		title = "Top Players",
		all = "Most time played",
		week = "Most time played this week",
		unit = "Clock",
	}),
}) :: { [string]: Words }

-- The two tabs: a picture and a word each.
export type Tab = { period: string, icon: string, word: string, on: boolean }
LeaderboardRules.TAB_ICONS =
	table.freeze({ all = "Star", week = "Calendar" }) :: { [string]: string }
LeaderboardRules.TAB_WORDS =
	table.freeze({ all = "All time", week = "This week" }) :: { [string]: string }
LeaderboardRules.CROWNED = 3 -- the top places that wear a crown

-- mine (issue 2883): this row is the player's own: their user id when the server sent ids, else their own place.
export type ScreenRow = {
	place: number,
	name: string,
	score: string,
	crown: boolean,
	id: number?,
	mine: boolean,
}
export type Screen = {
	key: string,
	title: string,
	line: string,
	picture: string,
	unit: string,
	time: boolean, -- (issue 3319) the scores are times ("99h 59m"): wider than a count, the row gives them more room
	tabs: { Tab },
	rows: { ScreenRow },
	foot: string, -- "You: 48th"
	footShort: string, -- "You: #48" (the clean look, switch boardLook)
	footScore: string, -- "1,240", or "" with no score yet
	empty: boolean, -- no names yet: the list says so
}
LeaderboardRules.EMPTY_WORDS = "Be the first!"

-- What board `board` shows on tab `period` (anything but "week" is all time), from the decoded tops and places.
-- `me` is the player's user id, to find their own row (nil: by their place alone).
function LeaderboardRules.screen(
	board: Board,
	period: string,
	tops: Tops,
	places: Places,
	me: number?
): Screen
	local shown = if period == "week" then "week" else "all"
	local words: Words = LeaderboardRules.WORDS[board.key]
		or { title = board.key, all = "", week = "", unit = board.picture }
	local tabs: { Tab } = {}
	for _, p in LeaderboardRules.PERIODS do
		table.insert(tabs, {
			period = p,
			icon = LeaderboardRules.TAB_ICONS[p],
			word = LeaderboardRules.TAB_WORDS[p],
			on = p == shown,
		})
	end
	local mineBy = places[board.key]
	local mine: Place? = if mineBy then mineBy[shown] else nil
	local myPlace: number? = if mine and mine.score > 0 then mine.place else nil
	local function say(score: number): string
		return if board.time then LeaderboardRules.playText(score) else Wallet.format(score)
	end
	local rows: { ScreenRow } = {}
	local byPeriod = tops[board.key]
	local listed: { Row } = (if byPeriod then byPeriod[shown] else nil) or {}
	for i, row in listed do
		if i > LeaderboardRules.SHOWN then
			break
		end
		local own = if row.id ~= nil and me ~= nil then row.id == me else myPlace == i
		table.insert(rows, {
			place = i,
			name = row.name,
			score = say(row.score),
			crown = i <= LeaderboardRules.CROWNED,
			id = row.id,
			mine = own,
		})
	end
	return {
		key = board.key,
		title = words.title,
		line = if shown == "week" then words.week else words.all,
		picture = board.picture,
		unit = words.unit,
		time = board.time == true,
		tabs = tabs,
		rows = rows,
		foot = LeaderboardRules.footText(mine),
		footShort = LeaderboardRules.footShort(mine),
		footScore = if mine and mine.score > 0 then say(mine.score) else "",
		empty = #rows == 0,
	}
end

return table.freeze(LeaderboardRules)
