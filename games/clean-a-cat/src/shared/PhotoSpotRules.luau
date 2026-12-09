--!strict
-- PhotoSpotRules (switch photoInView, issue 2412): where the photo camera stands so its tap box is inside the wash
-- view on every screen shape. The camera stood at one spot beside the tub (ScrubController's PHOTO_SPOT, 4.5 studs to
-- the side, 1 stud in front of the tub's middle). The wash view frames the cat by his height (WashScreenRules.
-- frontDistance), so a small cat brings the view in close, and on a narrow screen (a 4:3 or 16:10 tablet) the view's
-- visible width at that spot is under 4.5 studs: the camera stood past the screen's side, and on most screens a small
-- cat also put its foot under the screen's bottom (found by the WashHintPhoto gate scene, PR 2411).
--
-- With the switch on, ScrubController.showCamera asks place() for the spot each time the camera shows. It keeps the
-- old spot when the whole tap box is already on the screen with MARGIN to spare. Otherwise it takes the nearest floor
-- spot (STEP studs apart, within REACH of the old one) where:
--   * the whole tap box is on the screen, MARGIN of the screen's height clear of each edge and under the top bar,
--   * the camera stands beside the tub, not in it (CLEAR studs from the tub's middle along the floor),
--   * the camera stands beside the cat on the screen, not in front of him (no column of the screen holds both).
-- A spot further back beside the tub sees more of the floor, so that is where it usually goes. When no spot passes
-- (a screen far narrower than any device), the spot that leaves the least of the box off the screen is taken.
--
-- Pure and shared: the projection is Roblox's (vertical field of view, viewport pixels), so the specs and the UI gate
-- (tools/cloudcheck/uigate-scenes/WashHints.luau) check the same sums the client runs. A CFrame here is only read
-- for its Position and its Right, Up and Look vectors, so the cloud test runner (which has no CFrame) can pass
-- stand-ins with those four fields.

local PhotoSpotRules = {}

PhotoSpotRules.FLAG = "photoInView"
PhotoSpotRules.MARGIN = 0.04 -- of the screen's height, kept clear between the tap box and each edge
PhotoSpotRules.CLEAR = 3.5 -- studs: the tub's rim is about 2.9 from its middle, the camera's stand about 0.6 wide
PhotoSpotRules.STEP = 0.25 -- studs between the floor spots tried
PhotoSpotRules.REACH = 6 -- studs: the furthest a spot may be from the old one (the wash room is 13 each way)

export type Rect = { x1: number, y1: number, x2: number, y2: number }

-- The floor offsets tried, nearest first (in the tub's frame, X and Z), built once.
local OFFSETS: { Vector3 } = {}
do
	local n = math.floor(PhotoSpotRules.REACH / PhotoSpotRules.STEP)
	for i = -n, n do
		for k = -n, n do
			local offset = Vector3.new(i * PhotoSpotRules.STEP, 0, k * PhotoSpotRules.STEP)
			if offset.Magnitude <= PhotoSpotRules.REACH + 1e-6 then
				table.insert(OFFSETS, offset)
			end
		end
	end
	table.sort(OFFSETS, function(a: Vector3, b: Vector3): boolean
		local da, db = a.Magnitude, b.Magnitude
		if math.abs(da - db) > 1e-6 then
			return da < db
		end
		if a.Z ~= b.Z then
			return a.Z > b.Z -- of two as near, the one further back (more floor in view)
		end
		return a.X < b.X
	end)
end

-- `v` (in `frame`'s own axes: X right, Y up, -Z its look) as a point in the world.
function PhotoSpotRules.toWorld(frame: CFrame, v: Vector3): Vector3
	return frame.Position + frame.RightVector * v.X + frame.UpVector * v.Y - frame.LookVector * v.Z
end

-- `point` on a `viewport` sized screen seen from `eye` with a vertical field of view of `fov` degrees: its pixel
-- position and its depth (studs along the look; 0 or less is behind the eye).
function PhotoSpotRules.project(
	eye: CFrame,
	fov: number,
	viewport: Vector2,
	point: Vector3
): (Vector2, number)
	local d = point - eye.Position
	local depth = d:Dot(eye.LookVector)
	if depth <= 1e-3 then
		return Vector2.new(viewport.X / 2, viewport.Y / 2), depth
	end
	local k = (viewport.Y / 2) / math.tan(math.rad(fov) / 2)
	return Vector2.new(
		viewport.X / 2 + d:Dot(eye.RightVector) / depth * k,
		viewport.Y / 2 - d:Dot(eye.UpVector) / depth * k
	),
		depth
end

-- The screen rectangle around a box of `size` whose middle is `middle`, turned like `turn`, or nil when a corner is
-- behind the eye.
function PhotoSpotRules.rectOf(
	eye: CFrame,
	fov: number,
	viewport: Vector2,
	middle: Vector3,
	turn: CFrame,
	size: Vector3
): Rect?
	local x1: number = math.huge
	local y1: number = math.huge
	local x2: number = -math.huge
	local y2: number = -math.huge
	for _, sx in { -0.5, 0.5 } do
		for _, sy in { -0.5, 0.5 } do
			for _, sz in { -0.5, 0.5 } do
				local corner = middle
					+ turn.RightVector * (sx * size.X)
					+ turn.UpVector * (sy * size.Y)
					+ turn.LookVector * (sz * size.Z)
				local at, depth = PhotoSpotRules.project(eye, fov, viewport, corner)
				if depth <= 0.1 then
					return nil
				end
				x1 = math.min(x1, at.X)
				y1 = math.min(y1, at.Y)
				x2 = math.max(x2, at.X)
				y2 = math.max(y2, at.Y)
			end
		end
	end
	return { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
end

-- How many pixels of `rect` are past the screen's kept edges (0 when it fits): MARGIN of the height in from each
-- side, and under the top bar (`insetTop` pixels).
function PhotoSpotRules.overflow(rect: Rect, viewport: Vector2, insetTop: number): number
	local m = PhotoSpotRules.MARGIN * viewport.Y
	return math.max(0, m - rect.x1)
		+ math.max(0, rect.x2 - (viewport.X - m))
		+ math.max(0, insetTop + m - rect.y1)
		+ math.max(0, rect.y2 - (viewport.Y - m))
end

-- Is the whole of `rect` on the screen with the margins kept?
function PhotoSpotRules.fits(rect: Rect, viewport: Vector2, insetTop: number): boolean
	return PhotoSpotRules.overflow(rect, viewport, insetTop) <= 0
end

-- Do `a` and `b` share no column of the screen?
function PhotoSpotRules.sideBySide(a: Rect, b: Rect): boolean
	return a.x2 < b.x1 or a.x1 > b.x2
end

-- The middle of the tap box of `hit` over a camera whose stand's foot is at `foot`, at the tub `tub`.
function PhotoSpotRules.hitMiddle(tub: CFrame, foot: Vector3, hit: Vector3): Vector3
	return foot + tub.UpVector * (hit.Y / 2)
end

-- The tap box's rectangle on the screen for a camera at `foot`, or nil when it is behind the eye.
function PhotoSpotRules.hitRect(
	tub: CFrame,
	foot: Vector3,
	hit: Vector3,
	eye: CFrame,
	fov: number,
	viewport: Vector2
): Rect?
	return PhotoSpotRules.rectOf(
		eye,
		fov,
		viewport,
		PhotoSpotRules.hitMiddle(tub, foot, hit),
		tub,
		hit
	)
end

-- Where the camera's foot stands, in the world: `tub` is the tub's spot (base middle on the floor, front -Z), `spot`
-- the old spot in its frame, `hit` the tap box's size. The view: `eye` (the wash view's resting shot), `fov`,
-- `viewport` and the top bar `insetTop`; `catBox` and `catSize` the cat's bounding box, when there is a cat. The foot
-- keeps the tub's turn (ScrubController turns the lens to the tub's middle).
function PhotoSpotRules.place(
	tub: CFrame,
	spot: Vector3,
	hit: Vector3,
	eye: CFrame,
	fov: number,
	viewport: Vector2,
	insetTop: number,
	catBox: CFrame?,
	catSize: Vector3?
): Vector3
	local home = PhotoSpotRules.toWorld(tub, spot)
	local cat: Rect? = if catBox and catSize
		then PhotoSpotRules.rectOf(eye, fov, viewport, catBox.Position, catBox, catSize)
		else nil
	local first = PhotoSpotRules.hitRect(tub, home, hit, eye, fov, viewport)
	if first and PhotoSpotRules.fits(first, viewport, insetTop) then
		return home
	end
	local best = home
	local bestOver = if first then PhotoSpotRules.overflow(first, viewport, insetTop) else math.huge
	for _, offset in OFFSETS do
		local at = spot + offset
		if Vector3.new(at.X, 0, at.Z).Magnitude >= PhotoSpotRules.CLEAR then
			local foot = PhotoSpotRules.toWorld(tub, at)
			local rect = PhotoSpotRules.hitRect(tub, foot, hit, eye, fov, viewport)
			if rect then
				local over = PhotoSpotRules.overflow(rect, viewport, insetTop)
				local clear = cat == nil or PhotoSpotRules.sideBySide(rect, cat :: Rect)
				if over <= 0 and clear then
					return foot
				end
				if clear and over < bestOver then
					best, bestOver = foot, over
				end
			end
		end
	end
	return best
end

return table.freeze(PhotoSpotRules)
