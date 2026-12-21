--!strict
-- OpenArrowRules: the opening's edge arrow (switch openArrow, issue 3837; the first minute pass on a small Android
-- phone, docs/playtests/2026-12-first-minute-android.md findings 1 and 2). At "Take him to the tub" the tub was 46
-- studs behind the camera and at "Take the cat" the counter cat 19 studs behind it, and nothing on the screen said
-- which way to go: the show-how finger only taps a spot that is on the screen, and the floor trail starts at the
-- player's feet. While the target is off the screen a yellow arrow sits at the screen's edge on the target's side and
-- points toward it; the moment the target is on the screen it goes and the finger or the trail takes over.
-- Derek's wash loop page: no camera turning by itself, so the arrow shows the way and the player turns.
-- Only for the opening: the kitten's walk to the tub, and the take and the tub while the guide is on its list's first
-- goal (the first cats). Pure, so tests/specs/OpenArrowRules.spec.luau covers it; OpenArrowController draws it.
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))

local OpenArrowRules = {}

OpenArrowRules.FLAG = "openArrow"
OpenArrowRules.SIZE = 64 -- design px: the arrow's box (UI/GuideArrow's)
OpenArrowRules.NUDGE = 10 -- design px it moves toward the target and back
OpenArrowRules.NUDGE_SECONDS = 1.1
-- Kept from the screen's edges, as shares of the screen: a little at the top and sides, and the bottom third on a
-- touch screen, where the thumbstick and the jump button sit (the A06's view is 705 x 338)
OpenArrowRules.SIDE = 0.04
OpenArrowRules.TOP = 0.16
OpenArrowRules.BOTTOM = 0.34
OpenArrowRules.BOTTOM_PAD = 0.12 -- with no touch controls
-- A target this far inside the screen's edge counts as on the screen, so the arrow does not blink at the edge
OpenArrowRules.IN = 0.06

-- Whether the arrow may show with the guide at `at` (GuideRules.AT_ATTRIBUTE): while it is on its list's first goal,
-- or with no guide place (the opening, before the spa opens).
function OpenArrowRules.early(at: unknown): boolean
	if type(at) ~= "number" or at ~= at or at < 1 then
		return true
	end
	local _, base = GuideRules.listAt(at)
	return at - base <= 1
end

-- The arrow for `target`, a point in the camera's own space (camera.CFrame:PointToObjectSpace, so -Z is ahead), seen
-- through a camera whose view is `size` px with a vertical field of view `fov` degrees. `touch` keeps the bottom
-- third clear. Gives nil while the target is on the screen, else the arrow's middle in px from the view's top left
-- and its pointing angle in degrees (0 points right, 90 down).
function OpenArrowRules.place(
	target: Vector3,
	size: Vector2,
	fov: number,
	touch: boolean
): (Vector2?, number?)
	if size.X <= 0 or size.Y <= 0 or fov <= 0 then
		return nil, nil
	end
	local half = size / 2
	local tanY = math.tan(math.rad(fov) / 2)
	local tanX = tanY * size.X / size.Y
	local dir: Vector2
	if target.Z < 0 then
		-- ahead: where it falls on the screen, from the middle (y down)
		local depth = -target.Z
		local sx = target.X / depth / tanX -- -1 .. 1 across the screen
		local sy = -target.Y / depth / tanY
		local edge = 1 - OpenArrowRules.IN
		if math.abs(sx) <= edge and math.abs(sy) <= edge then
			return nil, nil -- on the screen: the finger or the trail shows it
		end
		dir = Vector2.new(sx * half.X, sy * half.Y)
	else
		-- behind (or level with the camera): turn to its side. The arrow goes to the left or right edge, tipped only a
		-- little up or down, so it reads as "turn this way" rather than "look at the floor".
		local side = if target.X < 0 then -1 else 1
		local across = math.max(math.abs(target.X), 1)
		local tip = math.clamp(-target.Y / across, -0.35, 0.35)
		dir = Vector2.new(side, tip)
	end
	if dir.Magnitude < 1e-6 then
		dir = Vector2.new(1, 0)
	end
	local left = size.X * OpenArrowRules.SIDE
	local right = size.X * (1 - OpenArrowRules.SIDE)
	local top = size.Y * OpenArrowRules.TOP
	local bottom = size.Y
		* (1 - (if touch then OpenArrowRules.BOTTOM else OpenArrowRules.BOTTOM_PAD))
	-- from the middle of the room along dir to the room's edge
	local middle = Vector2.new((left + right) / 2, (top + bottom) / 2)
	local reachX = if dir.X > 0
		then (right - middle.X) / dir.X
		elseif dir.X < 0 then (left - middle.X) / dir.X
		else math.huge
	local reachY = if dir.Y > 0
		then (bottom - middle.Y) / dir.Y
		elseif dir.Y < 0 then (top - middle.Y) / dir.Y
		else math.huge
	local at = middle + dir * math.min(reachX, reachY)
	return at, math.deg(math.atan2(dir.Y, dir.X))
end

return table.freeze(OpenArrowRules)
