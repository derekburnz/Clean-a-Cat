--!strict
-- BowFrontRules: the bow step's bow in plain sight (switch bowFront, issue 1521). Derek on dev, 2026-12-03: "bow is
-- hard to find on placing bow step make it not in the corner". The bow buttons stood at fixed spots beside the tub
-- (ScrubController's bowSpot), so where they landed on screen changed with the camera and the screen's shape. With
-- the switch on each bow is held at a spot on the SCREEN: the middle of the lower part, in front of the tub, at the
-- same apparent size on a phone and a big screen. It bobs a little and a yellow ring pulses behind it.
-- Pure, so tests/specs/BowFrontRules.spec.luau covers it; Spa/BowFront does the placing.
local BowFrontRules = {}

BowFrontRules.FLAG = "bowFront"
BowFrontRules.SCREEN_Y = 0.78 -- the bow's middle, as a share of the screen's height from the top
BowFrontRules.SPREAD = 0.3 -- between two bows side by side, as a share of the screen's height (three colours show)
BowFrontRules.CLEAR = 3.8 -- studs the bow floats in front of the cat's middle: past the tub's front rim (3 studs out)
BowFrontRules.LEAST_DEPTH = 2.5 -- studs from the camera, at the least
BowFrontRules.SEEN = 0.2 -- how wide the bow looks, as a share of the screen's height
BowFrontRules.BASE_WIDTH = 1 -- studs a bow model is wide at scale 1
BowFrontRules.SCALE_LEAST = 0.5
BowFrontRules.SCALE_MOST = 1.5 -- BowDrag's BUTTON_SCALE: never bigger than the bow was beside the tub
BowFrontRules.BOB = 0.06 -- studs the bow rises and falls
BowFrontRules.BOB_SECONDS = 1.6
BowFrontRules.RING = 1.5 -- the ring behind the bow, in bow widths across

-- How far from the camera the bow floats when the cat's middle is `distance` studs away.
function BowFrontRules.depth(distance: number): number
	if distance ~= distance then
		return BowFrontRules.LEAST_DEPTH
	end
	return math.max(BowFrontRules.LEAST_DEPTH, distance - BowFrontRules.CLEAR)
end

-- The bow model's scale at `depth` studs with a vertical field of view of `fov` degrees, so it looks SEEN of the
-- screen's height wide on every screen.
function BowFrontRules.scale(depth: number, fov: number): number
	local scale = BowFrontRules.SEEN
		* 2
		* depth
		* math.tan(math.rad(fov) / 2)
		/ BowFrontRules.BASE_WIDTH
	if scale ~= scale then
		return 1
	end
	return math.clamp(scale, BowFrontRules.SCALE_LEAST, BowFrontRules.SCALE_MOST)
end

-- Where bow `index` of `count` sits on a screen of `viewport` pixels: one bow in the middle, more side by side
-- around it, all on the SCREEN_Y line. A screen too narrow for the row squeezes it to fit.
function BowFrontRules.screen(index: number, count: number, viewport: Vector2): Vector2
	local gap = BowFrontRules.SPREAD * viewport.Y
	if count > 1 then
		gap = math.min(gap, viewport.X * 0.8 / (count - 1))
	end
	local x = viewport.X / 2 + (index - (count + 1) / 2) * gap
	return Vector2.new(x, BowFrontRules.SCREEN_Y * viewport.Y)
end

-- How far up the bow is `t` seconds in: a slow rise and fall of BOB studs. `still` (Reduced Motion) keeps it level.
function BowFrontRules.bob(t: number, still: boolean): number
	if still or t ~= t then
		return 0
	end
	return BowFrontRules.BOB * math.sin(t / BowFrontRules.BOB_SECONDS * 2 * math.pi)
end

return table.freeze(BowFrontRules)
