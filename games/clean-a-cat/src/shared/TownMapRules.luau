--!strict
-- TownMapRules: one tap travel round the town ring (issue 2047, Design-Agent's town-map spec, Derek 2026-12-08: "some
-- sort of better map where people don't necessarily have to leave their spa and walk around"). Behind the switch
-- townMap, off by default, and only while the ring is the placed layout (SpaLayout.ring, switch townRing).
-- The client sends TownTravel(spot), spot one of SPOTS: a station on the square, "Home" (the player's own spa) or
-- "Spa1" to "Spa6" (another spa's front step). The server checks it, refuses it while the player carries a cat or
-- within COOLDOWN seconds of their last trip, and moves the character itself; the client never sends a position.
-- Pure, so tests/specs/TownMapRules.spec.luau covers it.
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))
local TownPropRules = require(script.Parent:WaitForChild("TownPropRules"))

local TownMapRules = {}

TownMapRules.FLAG = "townMap"
TownMapRules.REMOTE = "TownTravel"
TownMapRules.WINDOW = "TownMap" -- the map card (UI/TownMapCard) and its Map button in the side column
TownMapRules.COOLDOWN = 2 -- seconds between trips
TownMapRules.HOME = "Home"
-- The travel fade (issue 2124): black in over FADE_SECONDS once a trip is sent, held until the character has moved
-- (at least MOVED_STUDS from where it stood) or HOLD_MAX seconds passed (the server refused), then out over
-- FADE_SECONDS: 0.4 s in all. None with Reduced Motion.
TownMapRules.FADE_SECONDS = 0.2
TownMapRules.HOLD_MAX = 1
TownMapRules.MOVED_STUDS = 8
TownMapRules.SPA_PREFIX = "Spa"
-- The square's stations, in the map's order, each at the town's Attachment Spot_<name> (Model-Agent's
-- CleanACat_Area_TownRing), whose -Z faces the fountain. (issue 2318) The town gift stand is gone; (issue 2403) its
-- Spot_Gift holds the group reward stand (issue 2341, GroupStandRules.STATION), whose pin sits in the sixth gap (GAP).
-- A station's pin and trip show only while its prop stands (shown: TownPropRules' switches for it).
TownMapRules.STATIONS = table.freeze({
	"Leaderboards",
	"Stall",
	"EventBooth",
	"Codes",
	"Board",
	"Feedback",
	"Gift",
}) :: { string }
-- (issue 2403) A station whose pin is not in the gap its place in STATIONS gives: the gap it is in.
TownMapRules.GAP = table.freeze({ Gift = 6 }) :: { [string]: number }
-- (issue 2403) The town map's picture while the winter town stands (Workspace SpaLayout.WINTER_ON_ATTRIBUTE)
TownMapRules.PICTURE = "TownMap"
TownMapRules.WINTER_PICTURE = "TownMapWinter"
TownMapRules.SPOT_PREFIX = "Spot_"
-- A trip to a station puts the player this many studs from its spot toward the fountain, facing the station.
TownMapRules.STATION_GAP = 6
-- A trip to a spa puts the player this many studs out from the plot's pivot on its street side (-Z), facing it:
-- just past the walk-in plot's front edge (about 35 studs from the pivot), on its forecourt.
TownMapRules.FRONT_STEP = 39

-- The trip `raw` names, or nil when it is not one: a station name, HOME, or SPA_PREFIX with a slot 1 to `plots`.
function TownMapRules.spot(raw: unknown, plots: number): string?
	if type(raw) ~= "string" or #raw > 16 then
		return nil
	end
	if raw == TownMapRules.HOME or table.find(TownMapRules.STATIONS, raw) then
		return raw
	end
	local digit: string? = string.match(raw, `^{TownMapRules.SPA_PREFIX}(%d)$`)
	local slot = if digit then tonumber(digit) else nil
	if slot and slot >= 1 and slot <= plots then
		return raw
	end
	return nil
end

-- The spa slot a trip goes to: the player's own for HOME, the named one for SpaN, nil for a station.
function TownMapRules.slotOf(spot: string, own: number?): number?
	if spot == TownMapRules.HOME then
		return own
	end
	local digit: string? = string.match(spot, `^{TownMapRules.SPA_PREFIX}(%d)$`)
	return if digit then tonumber(digit) else nil
end

-- (issue 2403) Whether `station`'s pin and trip show: its prop stands (TownPropRules: its switch and the one it needs
-- are on); a station with no prop always shows. Not a station: false.
function TownMapRules.shown(station: string, isOn: (string) -> boolean): boolean
	if not table.find(TownMapRules.STATIONS, station) then
		return false
	end
	for _, prop in TownPropRules.PROPS do
		if prop.station == station then
			return TownPropRules.stands(prop, isOn)
		end
	end
	return true
end

-- The map picture's Icons name: the winter one while the winter town stands.
function TownMapRules.picture(winter: boolean): string
	return if winter then TownMapRules.WINTER_PICTURE else TownMapRules.PICTURE
end

-- (homeDoorCat, issue 3885; Derek 2026-12-22: "teleport back to spa button missing from bottom middle when far away from
-- spa") Whether the player's cat stops a trip and hides the Home button: `carry` is their CarryRules.ATTRIBUTE. Off,
-- any value does, and it is "door" whenever the next customer's cat waits at the counter, so in a running spa the
-- button hardly ever showed. On, only a cat in the arms does.
TownMapRules.DOOR_FLAG = "homeDoorCat"

function TownMapRules.carried(carry: unknown, doorFree: boolean): boolean
	if doorFree then
		return carry == CarryRules.ARMS
	end
	return carry ~= nil
end

-- Whether a trip may start now: the switch and the ring on, no cat carried, and the cooldown passed since `last`.
function TownMapRules.allowed(
	on: boolean,
	ring: boolean,
	carrying: boolean,
	last: number?,
	now: number
): boolean
	if not on or not ring or carrying then
		return false
	end
	return last == nil or now - last >= TownMapRules.COOLDOWN
end

-- Whether the fade may lift: the character is `distance` studs from where the trip began, or `held` seconds passed.
function TownMapRules.fadeMayLift(distance: number, held: number): boolean
	return distance >= TownMapRules.MOVED_STUDS or held >= TownMapRules.HOLD_MAX
end

-- The map card (UI/TownMapCard, TownMapController). The picture CleanACat_UI_Town_Map is MAP_PIXELS across, north
-- up, centred on the fountain, PIXELS_PER_STUD to the stud (Model-Agent's numbers). The card shows only the middle of
-- it, VIEW_RADIUS studs round the fountain, so the ring fills the card on a phone.
TownMapRules.MAP_PIXELS = 1024
TownMapRules.PIXELS_PER_STUD = 2.18
TownMapRules.VIEW_RADIUS = 200
-- The spa roofs sit on the ring (SpaLayout.RING_RADIUS). The station pins stand on the square's edge in the world,
-- but on the card they sit PIN_RADIUS out, in each gap between two spas: at the real 60 studs six 44 px pins would
-- overlap on a phone. At 87 studs every pin is at least 86 studs from every other pin and roof, a fifth of the card.
TownMapRules.PIN_RADIUS = 87
-- A player within this many studs of their own plot's box counts as home; past it the Home button shows.
TownMapRules.HOME_MARGIN = 6

-- The part of the picture the card shows: (offset, size) in picture pixels, the same on both axes.
function TownMapRules.viewRect(): (number, number)
	local size = 2 * TownMapRules.VIEW_RADIUS * TownMapRules.PIXELS_PER_STUD
	return (TownMapRules.MAP_PIXELS - size) / 2, size
end

-- Where `x`, `z` studs from the fountain falls on the card's map, as a share of its width and height (0 to 1).
function TownMapRules.mapPoint(x: number, z: number): (number, number)
	local across = 2 * TownMapRules.VIEW_RADIUS
	return 0.5 + x / across, 0.5 + z / across
end

-- Spa `slot`'s bearing on the ring, as SpaLayout.slotPose turns it: slot 1 south (+Z), then clockwise from above.
function TownMapRules.spaAngle(slot: number): number
	return -(slot - 1) * math.pi / 3
end

-- Station `index` (of STATIONS)'s bearing: in the gap after spa `index`, so Leaderboards stands between spas 1 and 2.
function TownMapRules.stationAngle(index: number): number
	return -(index - 0.5) * math.pi / 3
end

-- Where station `index`'s pin sits on the card, as (x, z) studs from the fountain: in its gap at PIN_RADIUS, except
-- the mailbox (issue 2185), which stands on the Stall's bearing (TownPropRules.FALLBACK, 22 studs in from the Stall's
-- spot at 52): its pin sits on that bearing near the fountain, radius 12, 75 studs from the Stall's pin and 82 from
-- the pins beside it. At 30 (57 studs) it hid 26% of the Stall's pin on the shortest phone, where a pin is a fifth
-- of the card for its 44 px tap (UI gate TownMapAllPins at a06dev, issue 3459).
TownMapRules.INNER_PIN =
	table.freeze({ Feedback = table.freeze({ like = "Stall", radius = 12 }) }) :: {
		[string]: { like: string, radius: number },
	}

-- (stationLayout, issue 2567) With `spread`, a station that moved to its own spot (TownPropRules.SPREAD: the mailbox,
-- onto the next spa's bearing nearer the fountain) has its pin on that bearing, SPREAD_PIN_RADIUS out: the world's 36
-- studs. Further out (60) its pin and label covered 30% of the Stall's and Event Booth's pictures on a small phone
-- (UI gate, PR 2596).
TownMapRules.SPREAD_PIN_RADIUS = 36

-- (ringFront, issue 3527) With `front`, the mailbox stands beside the Ideas Board (TownPropRules.FRONT_SPOTS): its
-- pin is the inner one on the Board's bearing, as INNER_PIN did on the Stall's.
TownMapRules.FRONT_PIN =
	table.freeze({ Feedback = table.freeze({ like = "Board", radius = 12 }) }) :: {
		[string]: { like: string, radius: number },
	}

function TownMapRules.pinPoint(index: number, spread: boolean?, front: boolean?): (number, number)
	local station = TownMapRules.STATIONS[index]
	local ahead = if front then TownMapRules.FRONT_PIN[station] else nil
	local near = if ahead then table.find(TownMapRules.STATIONS, ahead.like) else nil
	if ahead and near then
		return TownMapRules.ringPoint(TownMapRules.stationAngle(near), ahead.radius)
	end
	local moved: TownPropRules.Spread? = if spread then TownPropRules.SPREAD[station] else nil
	local from = if moved then table.find(TownMapRules.STATIONS, moved.from) else nil
	if moved and from then
		return TownMapRules.ringPoint(
			TownMapRules.stationAngle(from) + math.rad(moved.turn),
			TownMapRules.SPREAD_PIN_RADIUS
		)
	end
	local inner = TownMapRules.INNER_PIN[station]
	local at = if inner then table.find(TownMapRules.STATIONS, inner.like) else nil
	if inner and at then
		return TownMapRules.ringPoint(TownMapRules.stationAngle(at), inner.radius)
	end
	local gap = TownMapRules.GAP[TownMapRules.STATIONS[index]] or index
	return TownMapRules.ringPoint(TownMapRules.stationAngle(gap), TownMapRules.PIN_RADIUS)
end

-- The point `radius` studs from the fountain at bearing `angle`, as (x, z).
function TownMapRules.ringPoint(angle: number, radius: number): (number, number)
	return math.sin(angle) * radius, math.cos(angle) * radius
end

-- (homeFar, issue 3767; Derek 2026-12-21: "add a spa teleport back button on bottom of screen if player is too far
-- from spa ... only show this or have it be there/function if far enough and disapear when close enough to spa") With
-- the switch on, the Home button is a "Spa" pill that shows only once the player is FAR studs out from their own plot's
-- box, measured along the floor, and goes again inside NEAR: the gap between the two keeps it from flickering at the
-- edge. FAR is past the spa's own forecourt (a spa trip lands FRONT_STEP from the pivot, about 10 studs out), so it
-- never shows on the walk or at the door.
TownMapRules.FAR_FLAG = "homeFar"
TownMapRules.FAR = 30
TownMapRules.NEAR = 20
TownMapRules.SPA_WORD = "Spa"

-- (teleportSpa, issue 4005; Derek 2026-12-22: "sometimes spa button (rename it teleport spa) stays in view when menus
-- are open") With the switch on the pill reads "Teleport Spa", and it and the town stands' names step away the moment
-- a window or a big reward popup opens.
TownMapRules.TELEPORT_FLAG = "teleportSpa"
TownMapRules.TELEPORT_WORD = "Teleport Spa"

-- The pill's words.
function TownMapRules.homeWord(teleport: boolean): string
	return if teleport then TownMapRules.TELEPORT_WORD else TownMapRules.SPA_WORD
end

-- (homeGone, issue 4763; Derek 2026-12-27: "remove the teleport back to spa button (the one that pops up when far away
-- from spa)") With the switch on the Home button never shows, near or far, in any of its looks: the "Teleport Spa" or
-- "Spa" pill, or the older round house. The map's own trip home stays (hudQuick shows no Map button).
TownMapRules.GONE_FLAG = "homeGone"

-- Whether the Home button shows: `shown` as TownMapController last asked, with no cat carried, and with `teleport`
-- never while a menu is open (`covered`). Never with `gone`.
function TownMapRules.homeShows(
	shown: boolean,
	carrying: boolean,
	covered: boolean,
	teleport: boolean,
	gone: boolean
): boolean
	return shown and not gone and not carrying and not (teleport and covered)
end

-- (spaClearCard, issue 4110; the Studio check after the live push of 2026-12-23: on a phone in town the Teleport Spa
-- button sat on Suds's "A new helper, hooray!" card, over its words and part of its Sure! button) With the switch on
-- the Home button also steps away while one of Suds's cards stands where it would be, and comes back when the card
-- goes. A card somewhere else (the small one at the top right) leaves it be.
TownMapRules.CARD_FLAG = "spaClearCard"
TownMapRules.CARD_GAP = 8 -- real px kept between the button and a card
TownMapRules.PILL_WIDE = 4 -- the pill's width in heights at most ("Teleport Spa" draws about 3.5)

-- Whether a card from `cardMin` to `cardMax` (screen px, its face and X counted) stands on the Home button from
-- `homeMin` to `homeMax`, or within CARD_GAP of it.
function TownMapRules.cardOver(
	homeMin: Vector2,
	homeMax: Vector2,
	cardMin: Vector2,
	cardMax: Vector2
): boolean
	local gap = TownMapRules.CARD_GAP
	return cardMin.X < homeMax.X + gap
		and cardMax.X > homeMin.X - gap
		and cardMin.Y < homeMax.Y + gap
		and cardMax.Y > homeMin.Y - gap
end

-- How far a point `offset` from the middle of the player's own plot box (in the box's own axes) is outside the box of
-- `size`, along the floor: 0 inside it. Height is not counted.
function TownMapRules.homeGap(offset: Vector3, size: Vector3): number
	local x = math.max(0, math.abs(offset.X) - size.X / 2)
	local z = math.max(0, math.abs(offset.Z) - size.Z / 2)
	return math.sqrt(x * x + z * z)
end

-- (homeFar) Whether the Spa pill shows at `gap` studs out (homeGap): past FAR to show, kept until inside NEAR once
-- `shown`.
function TownMapRules.farFromHome(gap: number, shown: boolean): boolean
	return gap > (if shown then TownMapRules.NEAR else TownMapRules.FAR)
end

-- Whether a point `offset` from the middle of the player's own plot box (in the box's own axes) is away from home:
-- outside the box of `size` grown by HOME_MARGIN on each side. Height is not counted.
function TownMapRules.away(offset: Vector3, size: Vector3): boolean
	local margin = TownMapRules.HOME_MARGIN
	return math.abs(offset.X) > size.X / 2 + margin or math.abs(offset.Z) > size.Z / 2 + margin
end

return table.freeze(TownMapRules)
