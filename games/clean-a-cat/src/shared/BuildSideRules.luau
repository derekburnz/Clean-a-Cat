--!strict
-- BuildSideRules: the Spa Level checklist as a bar down the left side of the Build window (switch spaSide, issue
-- 4205; Derek 2026-12-23: "put spa level up checklist showing whats needed as a bar along the left side menu of build
-- as its a little too cluttered right now"). With the switch on the wide Spa Level card leaves the stack over the
-- tabs (and, on a phone, the list's first place) and stands beside them: the level's picture and name, its count,
-- then one line per needed build with its picture, its name and a tick once it stands. The tabs and the rows take
-- the room to its right, so the main area is only tabs and rows.
-- Pure sizes and marks, so tests/specs/BuildSideRules.spec.luau covers them; UI/BuildSide draws the bar and
-- UI/BuildWindow gives it its place. Client only; off by default.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local BuildViewRules = require(script.Parent:WaitForChild("BuildViewRules"))
local SpaTierRules = require(script.Parent:WaitForChild("SpaTierRules"))

local BuildSideRules = {}

BuildSideRules.FLAG = "spaSide"
BuildSideRules.NEEDS = table.freeze({ "tierBar" }) -- the Spa Level bar itself: without it the level is a plain row

-- Design px.
BuildSideRules.GAP = 8 -- between the bar and the tabs and rows
BuildSideRules.SHARE = 0.22 -- of the window's inside width
BuildSideRules.MIN_WIDE = 172
BuildSideRules.MAX_WIDE = 224
BuildSideRules.LIST_MIN = 600 -- the rows keep this much width, or the level stays the card it was
BuildSideRules.EXTRA = 210 -- the window asks for this much more width while the bar may show, so the rows keep theirs
BuildSideRules.ROW_MIN = 52 -- a checklist line: its picture and two lines of words ("Painted" over "Counter")
BuildSideRules.ROW_GOOD = 58
BuildSideRules.ROW_MAX = 76
BuildSideRules.GAP_MIN = 4 -- over each checklist line
BuildSideRules.GAP_MAX = 36
BuildSideRules.TILE_MAX = 52 -- a line's picture: past this the words get the room
BuildSideRules.TILES_ROW = 46 -- the checklist as one row of pictures, where the lines have no room

-- Whether the level stands at the side when there is room for it.
function BuildSideRules.on(isOn: (string) -> boolean): boolean
	if not isOn(BuildSideRules.FLAG) then
		return false
	end
	for _, need in BuildSideRules.NEEDS do
		if not isOn(need) then
			return false
		end
	end
	return true
end

-- The bar's width for a window `inside` design px wide between its paddings, or 0 when the rows beside it would be
-- narrower than LIST_MIN (the level then stays the card over the tabs).
function BuildSideRules.width(inside: number): number
	if inside ~= inside then
		return 0
	end
	local wide = math.clamp(
		math.floor(inside * BuildSideRules.SHARE),
		BuildSideRules.MIN_WIDE,
		BuildSideRules.MAX_WIDE
	)
	if inside - wide - BuildSideRules.GAP < BuildSideRules.LIST_MIN then
		return 0
	end
	return wide
end

-- The least height the bar can be drawn at: what stands over and under the checklist (`fixed`) and, with boxes
-- still to tick (`must`), the checklist as one row of pictures. A checklist that is all ticks may go.
function BuildSideRules.least(fixed: number, count: number, must: boolean): number
	return fixed + (if must and count > 0 then BuildSideRules.TILES_ROW else 0)
end

-- How the checklist is drawn in `room` design px: each build on its own line (picture, name, mark), all of them as
-- one row of pictures with the mark on a corner, or not at all: "lines", "tiles" or "none".
function BuildSideRules.mode(room: number, count: number): string
	if count <= 0 or room ~= room then
		return "none"
	end
	if room >= count * (BuildSideRules.ROW_MIN + BuildSideRules.GAP_MIN) then
		return "lines"
	end
	return if room >= BuildSideRules.TILES_ROW then "tiles" else "none"
end

-- (spaRarer, issue 5218) How the rarer cats the level brings show in the bar, and the room they leave the checklist:
-- "full" (words, faces and chances) or "faces" (the faces alone) under it, else "none". `full` and `faces` are their
-- heights. The checklist comes first: it never loses its row of pictures to them (`must`: boxes still to tick).
function BuildSideRules.rarer(
	room: number,
	count: number,
	must: boolean,
	full: number,
	faces: number
): (string, number)
	local keeps = if must and count > 0 then BuildSideRules.TILES_ROW else 0
	if room - full >= keeps then
		return "full", room - full
	end
	if room - faces >= keeps then
		return "faces", room - faces
	end
	return "none", room
end

-- A picture's side in the one row of pictures: `count` of them, 6 px apart, share `wide` design px.
function BuildSideRules.tile(wide: number, count: number): number
	local each = math.floor((wide - 6 * math.max(count - 1, 0)) / math.max(count, 1))
	return math.clamp(each, 0, BuildSideRules.TILES_ROW - 6)
end

-- The height the bar asks its window for: each line at ROW_GOOD.
function BuildSideRules.good(fixed: number, count: number): number
	return fixed + math.max(count, 0) * (BuildSideRules.ROW_GOOD + BuildSideRules.GAP_MIN)
end

-- A checklist line's height and the gap over it, for `count` lines sharing `room` design px: the lines grow first,
-- up to ROW_MAX, then the gaps, up to GAP_MAX; what is left stays under the last line. Never under ROW_MIN.
function BuildSideRules.rows(room: number, count: number): (number, number)
	if count <= 0 or room ~= room then
		return BuildSideRules.ROW_MIN, BuildSideRules.GAP_MIN
	end
	local high = math.clamp(
		math.floor(room / count) - BuildSideRules.GAP_MIN,
		BuildSideRules.ROW_MIN,
		BuildSideRules.ROW_MAX
	)
	local gap =
		math.clamp(math.floor(room / count) - high, BuildSideRules.GAP_MIN, BuildSideRules.GAP_MAX)
	return high, gap
end

-- The bar's name on two lines, the level's step under the words: "Spa Level 1 → 2" is "Spa Level" over "1 → 2".
-- A name with no number at its end stays one line.
function BuildSideRules.title(text: string): (string, string?)
	local head, step = string.match(text, "^(.-)%s+(%d.*)$")
	if head == nil or head == "" then
		return text, nil
	end
	return head :: string, step :: string
end

-- The checklist of a level's row: its own pieces while it waits for them; once they all stand the row has no list
-- (BuildViewRules), so the level's needs come back as ticked pieces. Nothing for a row that is no level.
function BuildSideRules.pieces(row: BuildViewRules.Row): { BuildViewRules.Piece }
	local own: { BuildViewRules.Piece } = row.pieces or {}
	if row.state == "locked" or #own > 0 then
		return own
	end
	local up = SpaTierRules.up(row.id)
	local out: { BuildViewRules.Piece } = {}
	if up == nil then
		return out
	end
	for index, need in row.needs or up.needs do
		local item = BuildRules.ITEMS[need]
		table.insert(out, {
			number = index,
			icon = BuildViewRules.buildIcon(need),
			done = true,
			name = if item then item.name else nil,
		})
	end
	return out
end

-- A checklist line's mark: "done" (a tick once it stands), "building" (the hammer while it is built) or "todo" (an
-- empty ring).
function BuildSideRules.mark(done: boolean, building: boolean): string
	if done then
		return "done"
	end
	return if building then "building" else "todo"
end

-- What a screen reader and the gate read on a line: "Second Tub: built".
function BuildSideRules.says(name: string?, mark: string): string
	local what = if mark == "done"
		then "built"
		elseif mark == "building" then "being built"
		else "not built yet"
	return `{name or "The next piece"}: {what}`
end

return table.freeze(BuildSideRules)
