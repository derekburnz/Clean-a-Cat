--!strict
-- SupporterRules: the Top Supporters board on Bubble Square (issue 2351), behind the switch topSupporters, off by
-- default, and only while the ring is the placed layout (SpaLayout.ring).
--
-- It ranks players by the Robux they spent in this game, all time. The server counts a spend only from what Roblox
-- reports: a developer product's receipt (ProcessReceipt's CurrencySpent, once per receipt, inside the same save
-- write that grants it) and a pass bought in game (PromptGamePassPurchaseFinished on the server, at the price the
-- server read from Roblox). Nothing a client sends is ever counted. The total lives in the save field `supporter`
-- (SaveSchema) and is copied to an OrderedDataStore keyed by user id, which never leaves the server.
--
-- Guards for a young audience (Review-QA on PR 2355, monetization-policy):
--   - the board shows names and places only, never Robux amounts, and the foot shows the player's own place only
--     when they are on the board, so nobody reads "spend N more to pass someone";
--   - all time only, no weekly race; no crown, alert, toast or sound when someone is passed or joins the board;
--   - no buy button on the board and nothing opens by itself;
--   - each player can hide themselves (the face button at the board's foot): their entry is taken out of the store
--     and comes back only when they show themselves again;
--   - names are display names as Roblox gives them (Roblox filters them).
-- (issue 4712, switch supporterAmounts) Derek, 2026-12-25: "show an amount supported and make it update without players
-- needing to rejoin"; 2026-12-27: "just a cat icon shown for profile instead of the players character". That replaces
-- "never Robux amounts" above: with the switch on each row also carries the player's total and their user id (for the
-- face, never shown as text), and the foot shows the player's own total, still no place below the board and no gap to
-- the next one. The other guards stay, and a hidden player's name, id and total are never sent to anyone else.
-- Ties share a place ("1, 2, 2, 4"), so equal supporters are equal on the board too.
-- Pure, so tests/specs/SupporterRules.spec.luau covers it.
local SupporterRules = {}

SupporterRules.FLAG = "topSupporters"
SupporterRules.AMOUNTS_FLAG = "supporterAmounts" -- LiveFlagSwitches/supporterAmounts.luau (issue 4712)
SupporterRules.TOTAL_REMOTE = "SupporterTotal" -- the player's own total, to that player alone
SupporterRules.ATTRIBUTE = "TopSupporters" -- ReplicatedStorage: JSON of { Row }
SupporterRules.PLACE_ATTRIBUTE = "TopSupporterPlace" -- Player: their place, only while it is on the board
SupporterRules.SUPPORTED_ATTRIBUTE = "TopSupporterThanks" -- Player: true once they have supported (the foot's heart)
SupporterRules.HIDDEN_ATTRIBUTE = "TopSupporterHidden" -- Player: true while they hide themselves

SupporterRules.STORE = "CleanACat_Board_v1_Supporters_all"
SupporterRules.WRITE_SECONDS = 60 -- a player's total is written at most once a minute
SupporterRules.URGENT_SECONDS = 6 -- a purchase or a hide is written this soon (hides: one each 2 seconds)
SupporterRules.READ_SECONDS = 120 -- the top is read every 2 minutes
SupporterRules.SHOWN = 10 -- names on the board
SupporterRules.READ_TOP = 100 -- read so a hidden or nameless entry does not leave a gap
SupporterRules.MAX_SPEND = 1000000 -- the most one purchase can add; anything above is a bad value, not a buy
SupporterRules.HIDE_PER_SECOND = 0.5 -- RequestSupporterHide: one each 2 seconds
SupporterRules.HIDE_KEPT = 300 -- (issue 4712) seconds a hide still counts here after its player left: the store's next
-- reads may still hold the entry
SupporterRules.SIGN = "\u{E002}" -- Roblox's own Robux sign, drawn by its emoji font (nothing to upload)

-- Where the board stands (issue 2415): board 4 of the leaderboards' four board row, the board whose Ranks attribute is
-- RANKS (LeaderboardRules.screenIn; TownPropRules stands that row while this switch is on). Without that row
-- (townBoards off, or its model missing) a placeholder stand: the town's own Attachment SPOT if it has one, else on
-- the square's edge TURN radians round the fountain from the leaderboards, toward the Stall, in the gap between them
-- (the three board row is about 26 studs wide, the stand 9).
SupporterRules.RANKS = "Supporters"
SupporterRules.SPOT = "Spot_Supporters"
SupporterRules.LEAD_SPOT = "Spot_Leaderboards"
SupporterRules.TOWARD_SPOT = "Spot_Stall"
SupporterRules.CENTRE = "Fountain"
SupporterRules.TURN = math.rad(27)
SupporterRules.MODEL_NAME = "TownSupporters" -- a child of the placed town, not of its Stations folder
SupporterRules.SCREEN = "Screen"
SupporterRules.SCREEN_SIZE = Vector3.new(7, 8.6, 0.06) -- as a leaderboard's screen

export type Record = { spent: number, hidden: boolean }
-- id and robux (issue 4712): only with supporterAmounts on
export type Row = { name: string, place: number, id: number?, robux: number? }

-- A whole number of Robux from 0 up; anything else is 0.
local function whole(value: unknown): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return math.floor(value)
end

-- The save's `supporter` field, read safely: a missing or broken one is nothing spent, shown.
function SupporterRules.clean(raw: unknown): Record
	if type(raw) ~= "table" then
		return { spent = 0, hidden = false }
	end
	local data = raw :: { [any]: unknown }
	return { spent = whole(data.spent), hidden = data.hidden == true }
end

-- How many Robux one purchase adds: Roblox's own number, a whole number from 1 to MAX_SPEND, else 0.
function SupporterRules.spend(robux: unknown): number
	local amount = whole(robux)
	if amount > SupporterRules.MAX_SPEND then
		return 0
	end
	return amount
end

-- The record after a purchase of `robux` (SupporterRules.spend checks it first). A new record, never the old one.
function SupporterRules.add(raw: unknown, robux: unknown): Record
	local record = SupporterRules.clean(raw)
	record.spent += SupporterRules.spend(robux)
	return record
end

-- The record with the player shown or hidden.
function SupporterRules.withHidden(raw: unknown, hidden: boolean): Record
	local record = SupporterRules.clean(raw)
	record.hidden = hidden
	return record
end

-- What RequestSupporterHide may carry: a boolean, else nil (refused).
function SupporterRules.parseHide(raw: unknown): boolean?
	if type(raw) == "boolean" then
		return raw
	end
	return nil
end

-- What the store should hold for a record: its total while shown and above 0, nil (no entry) otherwise.
function SupporterRules.stored(record: Record): number?
	if record.hidden or record.spent <= 0 then
		return nil
	end
	return record.spent
end

-- Places for values sorted best first, ties sharing a place: { 50, 20, 20, 5 } -> { 1, 2, 2, 4 }.
function SupporterRules.places(values: { number }): { number }
	local out: { number } = {}
	for i, value in values do
		if i > 1 and value == values[i - 1] then
			out[i] = out[i - 1]
		else
			out[i] = i
		end
	end
	return out
end

export type Entry = { key: string, value: number }

-- The board from a sorted page (best first): entries above 0, not hidden and with a name, at most SHOWN, each with
-- its place among those shown (ties share). `nameOf(key)` gives a display name or nil; `hidden(key)` says a
-- player in this server hides themselves (their store entry may not be gone yet). Also each shown key's place.
-- `amounts` (issue 4712): each row also has the user id and the total.
function SupporterRules.board(
	page: { Entry },
	nameOf: (string) -> string?,
	hidden: (string) -> boolean,
	amounts: boolean?
): ({ Row }, { [string]: number })
	local kept: { Entry } = {}
	local names: { string } = {}
	for _, entry in page do
		if #kept >= SupporterRules.SHOWN then
			break
		end
		local value = whole(entry.value)
		local name = nameOf(entry.key)
		if value > 0 and name ~= nil and not hidden(entry.key) then
			table.insert(kept, { key = entry.key, value = value })
			table.insert(names, name)
		end
	end
	local values: { number } = {}
	for i, entry in kept do
		values[i] = entry.value
	end
	local placed = SupporterRules.places(values)
	local rows: { Row } = {}
	local byKey: { [string]: number } = {}
	for i, entry in kept do
		rows[i] = {
			name = names[i],
			place = placed[i],
			id = if amounts then tonumber(entry.key) else nil,
			robux = if amounts then entry.value else nil,
		}
		byKey[entry.key] = placed[i]
	end
	return rows, byKey
end

-- (issue 4712) The page with the players of this server at what their saves say now (`here`: key -> total, 0 for one
-- who hides or has spent nothing), best first: the store is read only each READ_SECONDS, a purchase shows at once.
function SupporterRules.withHere(page: { Entry }, here: { [string]: number }): { Entry }
	local out: { Entry } = {}
	for _, entry in page do
		if here[entry.key] == nil then
			table.insert(out, entry)
		end
	end
	for key, value in here do
		if value > 0 then
			table.insert(out, { key = key, value = value })
		end
	end
	table.sort(out, function(a: Entry, b: Entry): boolean
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.key < b.key -- equal totals keep one order from draw to draw
	end)
	return out
end

-- The foot line: the place while on the board, a thank you once they have supported, else "You". Never a number
-- for a place below the board, so it can never read as a gap to close.
function SupporterRules.footText(place: number?, supported: boolean, hidden: boolean): string
	if hidden then
		return "Hidden"
	end
	if place ~= nil then
		return `You: {SupporterRules.ordinal(place)}`
	end
	if supported then
		return "Thank you!"
	end
	return "You"
end

-- (issue 2885, switch boardLook) The clean look's foot, as footText with "You: #3" for a place.
function SupporterRules.footShort(place: number?, supported: boolean, hidden: boolean): string
	if not hidden and place ~= nil then
		return `You: #{place}`
	end
	return SupporterRules.footText(place, supported, hidden)
end

-- (issue 2885) Which row is the player's own: the row at their place whose name is theirs, else the only row at
-- their place (names can change between reads). Nil while hidden or off the board. (issue 4712) With ids on the rows
-- it is the row with the player's own id (`me`) and nothing else.
function SupporterRules.mineIndex(
	rows: { Row },
	place: number?,
	name: string,
	hidden: boolean,
	me: number?
): number?
	if hidden then
		return nil
	end
	if me ~= nil and rows[1] ~= nil and rows[1].id ~= nil then
		for i, row in rows do
			if row.id == me then
				return i
			end
		end
		return nil
	end
	if place == nil then
		return nil
	end
	local atPlace: { number } = {}
	for i, row in rows do
		if row.place == place then
			if row.name == name then
				return i
			end
			table.insert(atPlace, i)
		end
	end
	return if #atPlace == 1 then atPlace[1] else nil
end

-- 1 -> "1st", 2 -> "2nd", 11 -> "11th", 23 -> "23rd".
function SupporterRules.ordinal(n: number): string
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

-- Rows from a decoded attribute: at most SHOWN, each a string name (at most 40 characters) and a place from 1 up.
-- Anything else is dropped, so a bad attribute draws an empty board.
function SupporterRules.decode(raw: unknown): { Row }
	local out: { Row } = {}
	if type(raw) ~= "table" then
		return out
	end
	for i = 1, SupporterRules.SHOWN do
		local row: unknown = (raw :: any)[i]
		if type(row) ~= "table" then
			break
		end
		local name: unknown = (row :: any).name
		local place: unknown = (row :: any).place
		if type(name) == "string" and type(place) == "number" and place >= 1 and place == place then
			local id, robux = whole((row :: any).id), whole((row :: any).robux)
			table.insert(out, {
				name = name:sub(1, 40),
				place = math.floor(place),
				id = if id > 0 then id else nil,
				robux = if robux > 0 then robux else nil,
			})
		end
	end
	return out
end

-- `point` turned `angle` radians round the upright axis through `centre`, the way CFrame.Angles(0, angle, 0) turns.
function SupporterRules.turn(point: Vector3, centre: Vector3, angle: number): Vector3
	local x, z = point.X - centre.X, point.Z - centre.Z
	local c, s = math.cos(angle), math.sin(angle)
	return Vector3.new(centre.X + x * c + z * s, point.Y, centre.Z - x * s + z * c)
end

-- Which way to turn the leaderboards' spot (at `lead`) round the fountain (`centre`) for the board: TURN or -TURN,
-- whichever lands nearer `toward` (the Stall's spot; TURN when there is none). SupporterService turns the spot's
-- whole frame by it, so the board faces the fountain as the leaderboards do. The town's own SPOT, once the model
-- area adds one, is used as it is instead.
function SupporterRules.turnAngle(lead: Vector3, centre: Vector3, toward: Vector3?): number
	if toward == nil then
		return SupporterRules.TURN
	end
	local a = (SupporterRules.turn(lead, centre, SupporterRules.TURN) - toward).Magnitude
	local b = (SupporterRules.turn(lead, centre, -SupporterRules.TURN) - toward).Magnitude
	return if a <= b then SupporterRules.TURN else -SupporterRules.TURN
end

return table.freeze(SupporterRules)
