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

export type Card = {
	place: number,
	cat: string,
	rarity: string,
	dirt: number?,
	isNew: boolean,
}

export type Face = Card

export type Pick = { place: number, cat: string }

export type Layout = { count: number, upright: boolean }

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

-- The pill's size in design px for `count` faces, in a row or (`upright`) a column; the line over it not included.
function RecapPickRules.pill(count: number, upright: boolean): Vector2
	local along = count * RecapPickRules.FACE + math.max(0, count - 1) * RecapPickRules.GAP
	local pad = RecapPickRules.PAD
	if upright then
		return Vector2.new(RecapPickRules.FACE + 2 * pad.X, along + 2 * pad.Y)
	end
	return Vector2.new(along + 2 * pad.X, RecapPickRules.FACE + 2 * pad.Y)
end

-- Where face `index` (1 is the front most) sits inside the pill: its top left corner, design px.
function RecapPickRules.faceAt(index: number, upright: boolean): Vector2
	local step = (index - 1) * (RecapPickRules.FACE + RecapPickRules.GAP)
	local pad = RecapPickRules.PAD
	return if upright then Vector2.new(pad.X, pad.Y + step) else Vector2.new(pad.X + step, pad.Y)
end

-- How the pill is drawn in the room beside the card, design px: `roomRight` from the pill's left edge to the
-- screen's side, `roomUp(width)` from Next cat's bottom up to the first thing above a pill that wide (the screen's top,
-- the card's X, the coins). Every waiting face in a row when that fits, else in a column; else one face fewer, tried
-- the same way. A count of 0 means no room: no pill.
function RecapPickRules.layout(
	count: number,
	roomRight: number,
	roomUp: (width: number) -> number
): Layout
	for n = math.min(count, RecapPickRules.MAX), 1, -1 do
		for _, upright in { false, true } do
			local size = RecapPickRules.pill(n, upright)
			local wide = size.X + RecapPickRules.GEM_OUT.X
			if
				wide <= roomRight
				and size.Y + RecapPickRules.SAY_ROOM <= roomUp(math.max(wide, size.X))
			then
				return { count = n, upright = upright }
			end
		end
	end
	return { count = 0, upright = false }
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
	local parts = { `{layout.count}{if layout.upright then "u" else "r"}` }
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
