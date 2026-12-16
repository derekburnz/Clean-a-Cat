--!strict
-- RecapPickWideRules: the round 6 fixes of the wash loop polish (switch recapPickWide, issue 3212; Studio timing report
-- docs/playtests/2026-12-15-wash-loop-timing-r6.md).
--   1. recapPick's waiting cat faces showed only beside the usual recap card. The wide card (more than four coin rows,
--      two to a line: every recap of a new save) fills a phone's width, so no pill fits beside it and no face showed.
--      With the switch on, where the pill beside the card leaves a waiting face out, the faces stand inside the wide
--      card instead: one row in its foot, just left of Next cat, with the total moved left of them. Next cat keeps its
--      size and spot (recapCalm ends the foot with it), and a tap on a face does what it does in the pill.
--   2. "Build an upgrade" opened by itself at join. With the switch on a guide card that waits for calm (calmCards)
--      also waits for the first finished wash of the visit.
--   3. "Bring the cat to the tub" came about 4 s after the tap on "Open the spa!" (it waited for the first customer's
--      cat to reach the door, then for a settled screen). With the switch on it shows as the naming card closes, and
--      stays until the cat has been at the door for a while. Same card, same order, only the gap closed.
-- Pure, so tests/specs/RecapPickWideRules.spec.luau covers it. UI/Recap draws the faces; BubbleController holds the
-- cards. Nothing here decides anything the server decides.
local BubbleRules = require(script.Parent:WaitForChild("BubbleRules"))
local CalmCardRules = require(script.Parent:WaitForChild("CalmCardRules"))
local RecapPickRules = require(script.Parent:WaitForChild("RecapPickRules"))

local RecapPickWideRules = {}

RecapPickWideRules.FLAG = "recapPickWide"
-- The faces inside the card stand on recapCalm: only with it does Next cat end the foot, so a piece put before it
-- cannot move it.
RecapPickWideRules.CALM_FLAG = "recapCalm"

RecapPickWideRules.GAP = 12 -- design px between two faces inside the card (9 real px at the least scale; a gem and a star clear)
RecapPickWideRules.ROOM = 6 -- design px kept clear beyond the foot's own gaps, for the total's outline

-- Whether the faces may stand inside the wide card: this switch, recapPick with all it stands on, and recapCalm.
function RecapPickWideRules.on(isOn: (name: string) -> boolean): boolean
	return isOn(RecapPickWideRules.FLAG)
		and isOn(RecapPickWideRules.CALM_FLAG)
		and RecapPickRules.on(isOn)
end

-- The side of a face inside the card, design px: the tight look's (60: 45 real px at the card's least scale), never
-- taller than Next cat (`button`).
function RecapPickWideRules.face(button: number): number
	return math.min(RecapPickRules.TIGHT.face, button)
end

-- The width of a row of `count` faces of side `face`, design px.
function RecapPickWideRules.row(count: number, face: number): number
	return count * face + math.max(0, count - 1) * RecapPickWideRules.GAP
end

-- How many of `count` waiting faces fit in the foot, left of Next cat: `foot` is the foot's width, `total` and `next`
-- the widths of the total and of Next cat, `gap` the foot's own gap between two pieces, `face` a face's side, `scale`
-- the card's scale (a face is never drawn under a real tap size). Design px. 0 when not even one fits.
function RecapPickWideRules.fit(
	count: number,
	foot: number,
	total: number,
	next: number,
	gap: number,
	face: number,
	scale: number
): number
	if face * scale < RecapPickRules.TAP then
		return 0
	end
	local room = foot - total - next - 2 * gap - RecapPickWideRules.ROOM
	for n = math.min(count, RecapPickRules.MAX), 1, -1 do
		if RecapPickWideRules.row(n, face) <= room then
			return n
		end
	end
	return 0
end

-- Whether the faces go inside the card: only a wide card (`wide`), and only when that shows more of the waiting faces
-- than the pill beside the card does (`outside` faces there, `inside` here).
function RecapPickWideRules.inside(wide: boolean, outside: number, inside: number): boolean
	return wide and inside > outside
end

-- Where face `index` (1 is the front most, at the left) sits in its row: its left edge, design px.
function RecapPickWideRules.faceAt(index: number, face: number): number
	return (index - 1) * (face + RecapPickWideRules.GAP)
end

-- Join cards -------------------------------------------------------------------------------------------------------

-- Whether the guide card `id` waits for the visit's first finished wash (`washes`: customers' recap cards closed
-- this visit). Only a card calmCards already holds, so never the opening's own.
function RecapPickWideRules.waitsForWash(
	id: string?,
	washes: number,
	isOn: ((flag: string) -> boolean)?
): boolean
	return isOn ~= nil
		and isOn(RecapPickWideRules.FLAG)
		and CalmCardRules.holds(id, isOn)
		and washes < 1
end

RecapPickWideRules.TUB_GUIDE = "firstCustomer" -- BubbleRules: "Bring the cat to the tub" (contextAsks' words)
RecapPickWideRules.GUIDE_AFTER_DOOR = 6 -- seconds the tub guide stays once the cat is at the door
RecapPickWideRules.GUIDE_MAX = 20 -- seconds it stays at most

-- Whether the tub guide shows as Suds's naming card closes: the switch on, the save's list of shown cards loaded
-- (`seen`, nil until then) and the guide not in it. The opening keeps its order: where "Let's open the spa!" still
-- comes first (contextAsks off and that card not shown yet), the guide waits its turn as before.
function RecapPickWideRules.tubGuideNow(
	seen: { [string]: boolean }?,
	isOn: ((flag: string) -> boolean)?
): boolean
	if isOn == nil or seen == nil then
		return false
	end
	if not isOn(RecapPickWideRules.FLAG) or not isOn(BubbleRules.FLAG) then
		return false
	end
	if seen[RecapPickWideRules.TUB_GUIDE] == true then
		return false
	end
	return BubbleRules.contextOn(isOn) or seen.openSpa == true
end

-- The tub guide as it shows then: the card BubbleRules would pick with the first customer here.
function RecapPickWideRules.tubGuide(isOn: ((flag: string) -> boolean)?): BubbleRules.Bubble?
	return BubbleRules.pick({ [RecapPickWideRules.TUB_GUIDE] = true }, {}, isOn)
end

-- Whether the tub guide, shown `shownFor` seconds ago, goes now: `doorFor` is how long the cat has been at the door
-- (nil while it is not there yet).
function RecapPickWideRules.tubGuideOver(shownFor: number, doorFor: number?): boolean
	return shownFor >= RecapPickWideRules.GUIDE_MAX
		or (doorFor ~= nil and doorFor >= RecapPickWideRules.GUIDE_AFTER_DOOR)
end

return table.freeze(RecapPickWideRules)
