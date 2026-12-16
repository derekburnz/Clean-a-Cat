--!strict
-- RecapPickRules: the waiting cats beside Next cat on the recap card (switch recapPick, issue 3195; the design is
-- docs/design/clean-a-cat/features/waiting-cats.md, picked from issue 3194). After every wash the child sees who
-- waits behind the front cat as round faces in one pill outside the card, level with Next cat, and a tap on a face
-- takes that cat: the recap closes and the Next cat walk (nextCatCarry) goes to that cat's place with the same
-- RequestTakeCat(place). The server's own checks decide as before; nothing here decides anything.
-- Pure, so tests/specs/RecapPickRules.spec.luau covers it; UI/Recap draws the pill, RecapController and
-- CarryController act on a pick.
local RecapPickRules = {}

RecapPickRules.FLAG = "recapPick"
-- The switches it stands on: the carry and its Next cat walk, the server's pick, the cats on the counter, and the
-- touch controls hidden under the middle card (the pill sits where the jump button is). Not recapSide, which the
-- design named: dev holds that switch off (dev-switch-hold.txt, "an older recap layout") and shows the middle card on
-- every screen, so the pill is drawn beside whichever full card shows.
RecapPickRules.NEEDS = table.freeze({
	"customerCarry",
	"nextCatCarry",
	"queuePick",
	"counterLine",
	"recapControls",
})

-- How the recap closed when a face was tapped (beside WashUiFixesRules.NEXT and CLOSE).
RecapPickRules.PICK = "pick"

RecapPickRules.MAX = 3 -- faces at most
-- Design px (the recap card's own scale: 0.75 at the least, so a face is never under 49 real px).
RecapPickRules.FACE = 66 -- a face, its ink edge included
RecapPickRules.RING = 5 -- the ring in the rarity's colour
RecapPickRules.INK = 3 -- the ink edge round the ring
RecapPickRules.GEM = 28
RecapPickRules.GEM_EDGE = 3
RecapPickRules.GEM_OUT = Vector2.new(7, 6) -- how far the gem pokes past the face's lower right corner
RecapPickRules.NEW = 30 -- the star of a cat not in the Cat Index yet
RecapPickRules.NEW_OUT = 9 -- how far it pokes past the upper left corner
RecapPickRules.GAP = 16 -- between two faces
RecapPickRules.PAD = Vector2.new(12, 11) -- the pill round its faces
RecapPickRules.EDGE = 4 -- the pill's ink edge
RecapPickRules.SAY = "Or pick!"
RecapPickRules.SAY_SIZE = 22
RecapPickRules.SAY_ROOM = 34 -- the line over the pill and the gap under it
RecapPickRules.OFF = 10 -- between the card's right edge and the pill
RecapPickRules.CLEAR = 6 -- kept clear between the pill and the screen's side or a HUD piece above it

-- (issue 3202) The numbers one pill is drawn with. FULL is the design's; TIGHT is for the small phones, where the room
-- beside the middle card is under the 97 design px a full face needs (667 x 375 has 93, so it showed no face at all,
-- and 705 x 338 showed one): smaller faces closer together, still a real tap size (60 design px is 45 real px at the
-- card's least scale, 0.75). UI/Recap draws FULL wherever every waiting face fits that way and TIGHT only where it
-- shows more faces.
export type Look = {
	face: number,
	ring: number,
	ink: number,
	gem: number,
	gemEdge: number,
	gemOut: Vector2,
	new: number,
	newOut: number,
	gap: number,
	pad: Vector2,
	off: number,
	saySize: number,
	sayRoom: number,
}

RecapPickRules.FULL = table.freeze({
	face = RecapPickRules.FACE,
	ring = RecapPickRules.RING,
	ink = RecapPickRules.INK,
	gem = RecapPickRules.GEM,
	gemEdge = RecapPickRules.GEM_EDGE,
	gemOut = RecapPickRules.GEM_OUT,
	new = RecapPickRules.NEW,
	newOut = RecapPickRules.NEW_OUT,
	gap = RecapPickRules.GAP,
	pad = RecapPickRules.PAD,
	off = RecapPickRules.OFF,
	saySize = RecapPickRules.SAY_SIZE,
	sayRoom = RecapPickRules.SAY_ROOM,
}) :: Look

RecapPickRules.TIGHT = table.freeze({
	face = 60,
	ring = 4,
	ink = 3,
	gem = 24,
	gemEdge = 3,
	gemOut = Vector2.new(5, 3),
	new = 26,
	newOut = 5,
	gap = 12, -- the gem under one face and the star over the next stay clear of each other
	pad = Vector2.new(7, 8),
	off = 5,
	saySize = 19,
	sayRoom = 30,
}) :: Look

RecapPickRules.TAP = 44 -- real px: no face is ever drawn smaller

function RecapPickRules.look(tight: boolean?): Look
	return if tight then RecapPickRules.TIGHT else RecapPickRules.FULL
end

-- Whether the tight look may be drawn at the card's `scale`: only while its faces stay a real tap size.
function RecapPickRules.tightFits(scale: number): boolean
	return RecapPickRules.TIGHT.face * scale >= RecapPickRules.TAP
end

export type Card = {
	place: number,
	cat: string,
	rarity: string,
	dirt: number?,
	isNew: boolean,
}

export type Face = Card

export type Pick = { place: number, cat: string }

export type Layout = { count: number, upright: boolean, tight: boolean? }

-- A cat on the counter now: its place and kind (nil when the model carries none).
export type Seen = { place: number, kind: string? }

-- Whether the pill may show at all: its own switch and every switch it stands on. `isOn` is LiveFlags.isOn.
function RecapPickRules.on(isOn: (name: string) -> boolean): boolean
	if not isOn(RecapPickRules.FLAG) then
		return false
	end
	for _, name in RecapPickRules.NEEDS do
		if not isOn(name) then
			return false
		end
	end
	return true
end

-- The cats that get a face, front first: behind the front cat (Next cat already takes that one), only a place the
-- client knows the server would take (`pickable`, QueueViewRules.canPick: a customer already served), only a cat that
-- is out of its crate and sitting on the counter (`ready`), and MAX at most. With nothing to pick the list is empty
-- and no pill shows.
function RecapPickRules.faces(
	cards: { Card },
	pickable: { [number]: boolean },
	ready: ((place: number) -> boolean)?
): { Face }
	local sorted = table.clone(cards)
	table.sort(sorted, function(a: Card, b: Card): boolean
		return a.place < b.place
	end)
	local out: { Face } = {}
	for _, card in sorted do
		if #out >= RecapPickRules.MAX then
			break
		end
		if card.place <= 1 or pickable[card.place] ~= true then
			continue
		end
		if ready == nil or not ready(card.place) then
			continue
		end
		table.insert(out, {
			place = card.place,
			cat = card.cat,
			rarity = card.rarity,
			dirt = card.dirt,
			isNew = card.isNew,
		})
	end
	return out
end

-- The pill's size in design px for `count` faces, in a row or (`upright`) a column, in the full look or the `tight`
-- one; the line over it not included.
function RecapPickRules.pill(count: number, upright: boolean, tight: boolean?): Vector2
	local look = RecapPickRules.look(tight)
	local along = count * look.face + math.max(0, count - 1) * look.gap
	local pad = look.pad
	if upright then
		return Vector2.new(look.face + 2 * pad.X, along + 2 * pad.Y)
	end
	return Vector2.new(along + 2 * pad.X, look.face + 2 * pad.Y)
end

-- Where face `index` (1 is the front most) sits inside the pill: its top left corner, design px.
function RecapPickRules.faceAt(index: number, upright: boolean, tight: boolean?): Vector2
	local look = RecapPickRules.look(tight)
	local step = (index - 1) * (look.face + look.gap)
	local pad = look.pad
	return if upright then Vector2.new(pad.X, pad.Y + step) else Vector2.new(pad.X + step, pad.Y)
end

-- How the pill is drawn in the room beside the card, design px: `roomRight` from the pill's left edge to the
-- screen's side, `roomUp(width)` from Next cat's bottom up to the first thing above a pill that wide (the screen's top,
-- the card's X, the coins). Every waiting face in a row when that fits, else in a column; else one face fewer, tried
-- the same way. A count of 0 means no room: no pill. `tight` asks the same of the tight look (issue 3202).
function RecapPickRules.layout(
	count: number,
	roomRight: number,
	roomUp: (width: number) -> number,
	tight: boolean?
): Layout
	local look = RecapPickRules.look(tight)
	for n = math.min(count, RecapPickRules.MAX), 1, -1 do
		for _, upright in { false, true } do
			local size = RecapPickRules.pill(n, upright, tight)
			local wide = size.X + look.gemOut.X
			if wide <= roomRight and size.Y + look.sayRoom <= roomUp(math.max(wide, size.X)) then
				return { count = n, upright = upright, tight = tight == true }
			end
		end
	end
	return { count = 0, upright = false, tight = tight == true }
end

-- The counter place the walk goes to for `pick`, from the cats on the counter now (`cats`: each one's place and
-- kind). The line can move between the tap and the walk: the same cat at the place tapped, else that kind of cat at
-- the nearest place (a cat ahead of it left, so it stepped up). nil when that cat is gone: the walk takes the front
-- cat, as Next cat does.
function RecapPickRules.resolve(pick: Pick, cats: { Seen }): number?
	local best: number? = nil
	for _, cat in cats do
		if cat.kind ~= pick.cat then
			continue
		end
		if cat.place == pick.place then
			return cat.place
		end
		if best == nil or math.abs(cat.place - pick.place) < math.abs(best - pick.place) then
			best = cat.place
		end
	end
	return best
end

-- One string per drawn pill: it is built again only when this changes.
function RecapPickRules.key(faces: { Face }, layout: Layout): string
	local parts =
		{ `{layout.count}{if layout.upright then "u" else "r"}{if layout.tight then "t" else ""}` }
	for index = 1, math.min(#faces, layout.count) do
		local face = faces[index]
		table.insert(
			parts,
			`{face.place}:{face.cat}:{face.dirt or 0}:{if face.isNew then 1 else 0}`
		)
	end
	return table.concat(parts, "|")
end

return table.freeze(RecapPickRules)
