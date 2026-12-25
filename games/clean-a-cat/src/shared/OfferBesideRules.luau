--!strict
-- OfferBesideRules (switch offerBeside, issue 4579): when the Starter Pack button and the Join group tile stand left of
-- the 2x money button, and where. The right side under the goal card is where a thumb turns the camera, so on a touch
-- screen nothing pressable waits there. A mouse or a controller has no thumb on the screen: a computer and a TV keep the
-- Starter Pack's bigger ad under the goal card.
-- Pure, so tests/specs/OfferBesideRules.spec.luau covers it. All px are real, from the top left.
local OfferBesideRules = {}

OfferBesideRules.FLAG = "offerBeside"
OfferBesideRules.GAP = 8 -- between the offers and the 2x money button
OfferBesideRules.MENU_CLEAR = 6 -- between the quick menu and the offers
OfferBesideRules.MENU_LEAST = 3 -- the least of it before the offers go under the menu's line
-- the quick menu's words when its one line has to make room (a Galaxy A06): the width over TextService's, and the
-- design px between two words
OfferBesideRules.WIDER = 1.2
OfferBesideRules.CLEAR = 3

-- Whether the offers stand there now. `isOn` answers for a switch, `short` is a phone held sideways (Kit.screenScale).
function OfferBesideRules.on(
	isOn: (key: string) -> boolean,
	short: boolean,
	touch: boolean
): boolean
	return touch
		and isOn(OfferBesideRules.FLAG)
		and isOn("boostBeside")
		and isOn("hudQuick")
		and (not short or isOn("phoneMenu"))
end

-- The offers' right edge and top. `edge` is the left edge of what they stand beside and `top` its top; `wide` is their
-- drawn width. `menuRight` and `menuBottom` are the quick menu's drawn right and bottom edges, or nil with no menu:
-- offers that would come over it go under its line instead, left of `cardLeft`, the goal card's left edge.
function OfferBesideRules.spot(
	edge: number,
	top: number,
	wide: number,
	menuRight: number?,
	menuBottom: number?,
	cardLeft: number?
): (number, number)
	local right = edge - OfferBesideRules.GAP
	if menuRight and menuBottom and right - wide < menuRight + OfferBesideRules.MENU_LEAST then
		if cardLeft then
			right = math.min(right, cardLeft - OfferBesideRules.GAP)
		end
		return right, math.max(top, menuBottom + OfferBesideRules.MENU_CLEAR)
	end
	return right, top
end

-- The gap between the quick menu's buttons on one line: `gap`, or less when the line would come over the offers, never
-- under `least` (where its words still stand apart). `room` is the px the line may take, `side` a button's side.
function OfferBesideRules.lineGap(
	gap: number,
	least: number,
	room: number,
	count: number,
	side: number
): number
	if count < 2 or count * side + (count - 1) * gap <= room then
		return gap
	end
	return math.min(gap, math.max(least, math.floor((room - count * side) / (count - 1))))
end

return table.freeze(OfferBesideRules)
