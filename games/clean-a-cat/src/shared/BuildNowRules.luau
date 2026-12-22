--!strict
-- BuildNowRules: a build in progress is plain to see in the Build window (switch buildNow, issue 4023; Derek
-- 2026-12-22: "make the in progress builds more obvious", on a picture of the Build window where the running build was
-- one small pill with a thin bar over the Spa Level card). With the switch on:
--   * the strip at the window's top shows each running build as a wide card that is itself a thick progress bar: the
--     build's picture with a hammer badge, its name, and the time left in big outlined digits, filling in pink. The
--     cards share the strip's spare width, so one build fills the row; the strip is as tall as before;
--   * the build's own row in the list says "Building" beside the hammer, with the same bar where its button was;
--   * on the Spa Level card the piece being built wears the hammer, and the card says "Building: Third Tub".
-- Pure layout and words, so tests/specs/BuildNowRules.spec.luau covers them; UI/BuildNow draws the pieces,
-- UI/HUD/BuildTracker places the cards and UI/BuildWindow the row's bar. Client only; off by default.
local BuildNowRules = {}

BuildNowRules.FLAG = "buildNow"
BuildNowRules.WORD = "Building"
BuildNowRules.ICON = "Build" -- HUD/Icons: the blue hammer of the Build button, the one picture for "being built"

export type Piece = {
	width: number, -- the whole piece: a pill and the buttons that go with it (Finish now, the bell)
	grows: boolean, -- a running build's card: it takes a share of its row's spare width
}
export type Spot = { row: number, x: number }

-- The strip's pieces once the running builds' cards have taken their row's spare width. `pieces[i]` sits at
-- `spots[i]` (FinishPillRules.place: its row and left edge) in a strip `room` wide with `gap` between pieces. Each
-- row's spare width is shared evenly by the cards in it; a row with no card, or with no room to spare, stays as it
-- is. Returns each piece's extra width (whole px) and its new left edge.
function BuildNowRules.stretch(
	pieces: { Piece },
	spots: { Spot },
	room: number,
	gap: number
): ({ number }, { number })
	local extra: { number } = table.create(#pieces, 0)
	local lefts: { number } = table.create(#pieces, 0)
	local used: { [number]: number } = {}
	local growers: { [number]: number } = {}
	for index, piece in pieces do
		local row = spots[index].row
		used[row] = (used[row] or -gap) + piece.width + gap
		growers[row] = (growers[row] or 0) + (if piece.grows then 1 else 0)
	end
	local at: { [number]: number } = {}
	for index, piece in pieces do
		local row = spots[index].row
		local spare = room - used[row]
		local count = growers[row]
		local more = 0
		if piece.grows and count > 0 and spare == spare and spare > 0 then
			more = spare // count
		end
		extra[index] = more
		lefts[index] = at[row] or 0
		at[row] = lefts[index] + piece.width + more + gap
	end
	return extra, lefts
end

-- The fill's width as a share of its bar for `share` (0 to 1) done, on a bar whose height is `ratio` of its width.
-- Never narrower than the bar is tall, so its round end stays inside the bar's own round end (BarRoundRules); at
-- nothing done it is the circle at the bar's start, where the card's picture stands.
function BuildNowRules.fill(share: number, ratio: number): number
	local s = if share ~= share then 0 else math.clamp(share, 0, 1)
	local r = if ratio ~= ratio then 0 else math.clamp(ratio, 0, 1)
	return r + s * (1 - r)
end

-- A running row's small line with its countdown taken out, since the row's bar now carries the time:
-- "3 tubs: Ready in 30s" reads "3 tubs", "Ready in 5m" reads "". Any other line comes back as it is.
function BuildNowRules.rowSay(say: string): string
	local from = string.find(say, "Ready in ", 1, true)
	if from == nil then
		return say
	end
	-- the words before it, without the ": " or " · " that joined them to the countdown
	local rest = (string.gsub(string.sub(say, 1, from - 1), "%s+$", ""))
	for _, joint in { ":", "·" } do
		if #rest >= #joint and string.sub(rest, -#joint) == joint then
			rest = (string.gsub(string.sub(rest, 1, #rest - #joint), "%s+$", ""))
			break
		end
	end
	return rest
end

-- The Spa Level card's line while the piece it names is being built: "Next: Third Tub" reads "Building: Third Tub".
function BuildNowRules.nextSay(line: string, building: boolean): string
	if not building then
		return line
	end
	local rest = string.match(line, "^Next: (.+)$")
	return if rest then `{BuildNowRules.WORD}: {rest}` else line
end

-- How a card's words room (design px beside its picture) is split between its name and its time, given the width
-- each needs at its full size. When both fit, the time gets what it needs and the name the rest. When they do not
-- (two cards on a phone at the largest text size), each gets its share of the room, so both shrink alike and neither
-- is cut short for the other. Returns the name's width and the time's.
function BuildNowRules.split(room: number, nameNeeds: number, timeNeeds: number): (number, number)
	local space = math.max(0, room)
	local name = if nameNeeds ~= nameNeeds then 0 else math.max(0, math.ceil(nameNeeds))
	local time = if timeNeeds ~= timeNeeds then 0 else math.max(0, math.ceil(timeNeeds))
	if name + time <= space then
		return space - time, time
	end
	local timeWide = math.floor(space * time / (name + time))
	return space - timeWide, timeWide
end

return table.freeze(BuildNowRules)
