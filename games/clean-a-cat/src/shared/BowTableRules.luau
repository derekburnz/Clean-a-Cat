--!strict
-- BowTableRules: the bow step's bows on a little side table (switch bowTable, issue 1720). Derek, 2026-12-04: "add a
-- little table on the side of minigame scene with the bow on it so they can grab off that instead of it floating".
-- Model-Agent's CleanACat_Prop_BowTable (PR 1805) stands beside the tub with three small stands on it, each with an
-- Attachment BowSpot1 to BowSpot3, left to right as the player sees it. While the switch is on a bow shown for the
-- bow step sits on a stand at scale 1 (at BowDrag's 1.5 they overlap) and bowFront's floating spot is not used.
-- Pure, so tests/specs/BowTableRules.spec.luau covers it; Spa/BowTable does the placing.
local BowTableRules = {}

BowTableRules.FLAG = "bowTable"
BowTableRules.ASSET = "CleanACat_Prop_BowTable"
BowTableRules.NAME = "BowTable" -- the copy's name beside the bow buttons
-- In the tub's frame, as Model-Agent measured it from the wash camera: all three bows show on a 16:9 phone and a
-- 4:3 tablet, clear of the cat, the tub and the step line; the photo camera keeps the other side.
BowTableRules.OFFSET = Vector3.new(4.7, 0, 2.4)
BowTableRules.YAW = math.rad(40)
BowTableRules.SPOTS = 3
BowTableRules.BOW_SCALE = 1
-- The tap box round a bow on its stand, in studs: a bow is about 40 px across on a 667 by 375 phone there, so the
-- box is wider and taller than the bow (Model-Agent on the issue). The depth stays the button's own.
BowTableRules.TAP_WIDTH = 1.2
BowTableRules.TAP_HEIGHT = 1.4
BowTableRules.RING = 1.5 -- the yellow ring behind a bow, in bow widths across
BowTableRules.RING_PULSE = 1.1 -- seconds

-- The stand bow `index` of `count` shown sits on, 1 to SPOTS: one bow takes the middle stand, two the outer ones,
-- three one each. An index or a count out of range keeps the bow on a real stand.
function BowTableRules.spot(index: number, count: number): number
	local spots = BowTableRules.SPOTS
	if index ~= index or count ~= count then
		return math.ceil(spots / 2)
	end
	local shown = math.clamp(math.floor(count), 1, spots)
	local at = math.clamp(math.floor(index), 1, shown)
	if shown == 1 then
		return math.ceil(spots / 2)
	end
	if shown == 2 then
		return if at == 1 then 1 else spots
	end
	return at
end

function BowTableRules.spotName(index: number, count: number): string
	return `BowSpot{BowTableRules.spot(index, count)}`
end

-- The ring's size behind a bow `t` seconds in, as a share of its full size: a slow pulse between 0.8 and 1.
-- `still` (Reduced Motion) keeps it at 1.
function BowTableRules.pulse(t: number, still: boolean): number
	if still or t ~= t then
		return 1
	end
	return 0.9 + 0.1 * math.sin(t / BowTableRules.RING_PULSE * 2 * math.pi)
end

-- (switch bowTableSeen, issue 1868) Derek on dev, 2026-12-06: "for the table the bow is still hovering on the left
-- maybe move it closer forward so it can be seen and outline just the border of it yellow and the paw showing dragging
-- is too big and not even dragging to proper spot". The table stood at a fixed spot beside the tub, so where it
-- landed on screen changed with the camera, the screen's shape and the way the tub is turned. With the switch on it
-- stands in front of the tub where the wash camera sees it on every screen: the middle stand's bow FRONT_Y down the
-- screen and FRONT_SIDE screen heights left of the middle, the table turned FRONT_YAW so its far end points at the
-- cat. The bow's own edge is outlined in yellow (no filled ring), and the drag hint ends on the outline on the cat.
BowTableRules.SEEN_FLAG = "bowTableSeen"
BowTableRules.FRONT_Y = 0.72 -- the middle stand's bow, as a share of the screen's height from the top
BowTableRules.FRONT_SIDE = 0.6 -- screen heights left of the screen's middle
BowTableRules.FRONT_EDGE = 0.34 -- screen heights it keeps from the left edge (about half the table as it is seen)
BowTableRules.FRONT_CLEAR = 3.2 -- studs it keeps in front of the cat: past the tub's front rim
BowTableRules.FRONT_LEAST = 4 -- studs from the camera, at the least
BowTableRules.FRONT_YAW = math.rad(30)
BowTableRules.OUTLINE_DIM = 0.35 -- the outline's transparency at the low point of its pulse

-- Where the middle stand's bow goes, from the camera: `ahead` studs along the camera's flat look and `side` studs
-- to its right (negative is left). `above` is how far the camera is over the bow's height, `pitch` the radians it
-- looks down, `fov` its field of view top to bottom in degrees, `viewport` the screen in pixels and `catAhead` the
-- cat's distance along the flat look. Nil when the camera cannot see the stand's height at FRONT_Y (it is level
-- with the bow or under it): the table keeps its old spot.
function BowTableRules.front(
	above: number,
	pitch: number,
	fov: number,
	viewport: Vector2,
	catAhead: number
): (number?, number?)
	if above ~= above or pitch ~= pitch or fov ~= fov or catAhead ~= catAhead then
		return nil, nil
	end
	if above <= 0 or fov <= 0 or fov >= 180 or viewport.Y <= 0 or viewport.X <= 0 then
		return nil, nil
	end
	local t = math.tan(math.rad(fov) / 2)
	local down = (2 * BowTableRules.FRONT_Y - 1) * t -- the slope under the camera's look that lands on FRONT_Y
	local bottom = math.sin(pitch) + down * math.cos(pitch)
	if bottom <= 0.01 then
		return nil, nil
	end
	local ahead = above * (math.cos(pitch) - down * math.sin(pitch)) / bottom
	local most = math.max(BowTableRules.FRONT_LEAST, catAhead - BowTableRules.FRONT_CLEAR)
	ahead = math.clamp(ahead, BowTableRules.FRONT_LEAST, most)
	local depth = ahead * math.cos(pitch) + above * math.sin(pitch)
	-- a narrow screen has less room at the side: the stand keeps FRONT_EDGE from the left edge
	local share = math.clamp(
		viewport.X / viewport.Y / 2 - BowTableRules.FRONT_EDGE,
		0,
		BowTableRules.FRONT_SIDE
	)
	return ahead, -share * 2 * t * depth
end

-- The bow's yellow outline `t` seconds in: its transparency, a slow pulse between 0 and OUTLINE_DIM. `still`
-- (Reduced Motion) keeps it solid.
function BowTableRules.outline(t: number, still: boolean): number
	if still or t ~= t then
		return 0
	end
	local wave = (math.sin(t / BowTableRules.RING_PULSE * 2 * math.pi) + 1) / 2
	return BowTableRules.OUTLINE_DIM * wave
end

return table.freeze(BowTableRules)
