--!strict
-- WashNearRules (switch washNear, issue 4629): on a phone the wash camera frames the cat larger. Derek, 2026-12-25:
-- "The minigame on mobile makes the cats feel a little too zoomed out and hard to see", and "make sure whatever you
-- change for zoom level still shows everything needed for minigame".
--
-- WashScreenRules frames him at FRONT_FILL (0.35) of the screen's height, small enough to clear a row of step dots over
-- his head and a tool tray under him. Neither is there now (the steps are the list at the left, the tools stand on the
-- table), so on a phone he may fill up to FILL. The top of his head stays where it was on the screen, under the wash
-- bar: all of the growth goes down, into the space the tray had.
--
-- What holds the camera back is what stands beside the tub: the tool table on the screen's right and the photo camera
-- on its left. Both must be in view at once, so the wash never moves its camera between steps. fill() takes the largest
-- cat that leaves room for both, pan() slides the view between them. A wide phone gives most cats 0.42 to 0.45, a 16:9
-- one 0.38 to 0.45 (a taller cat stands further off, so more fits beside him).
--
-- The photo camera: PhotoSpotRules wants its whole tap box on the screen, feet too, and this close that is only true
-- behind the tub, where the foam hides the camera. photoSpot() asks for the camera's body (what a player sees and
-- taps) and lets the stand's legs run off the bottom, so it stays beside the tub in plain sight.
--
-- Pure: tests/specs/WashNearRules.spec.luau checks the cat, the table and the camera on phone screens with the sizes of
-- the game's own cats, and the UI gate scene WashNear checks them against the real HUD. Spa/WashView reads it when it
-- measures a cat's shot, ScrubController when it stands the photo camera.
local BowTableRules = require(script.Parent:WaitForChild("BowTableRules"))
local PhotoSpotRules = require(script.Parent:WaitForChild("PhotoSpotRules"))
local WashScreenRules = require(script.Parent:WaitForChild("WashScreenRules"))

local WashNearRules = {}

WashNearRules.FLAG = "washNear"
WashNearRules.PHONE_BELOW = 500 -- px: a touch screen shorter than this is a phone (the smallest tablet's is 600)
WashNearRules.FILL = 0.45 -- of the screen's height: his box at the most
WashNearRules.STEP = 0.01 -- between the fills tried, from FILL down to WashScreenRules.FRONT_FILL
-- Of the screen's height, kept clear at each side: a sliver, or on a long phone the width of its notch (47 of 390 px).
WashNearRules.EDGE = 0.02
WashNearRules.EDGE_LONG = 0.12
WashNearRules.LONG = 1.9 -- width over height past which a phone may have a notch at its side
-- The table's outer stand as the camera sees it (BowTableRules.RIGHT_*, the stands 1.25 studs apart, the table turned
-- 30 degrees): the far side of the bow or tool on it, right of the cat's middle, and how much nearer than him it is (its
-- own near side).
WashNearRules.TABLE_OUT = BowTableRules.RIGHT_GAP + 1.58
WashNearRules.TABLE_NEAR = BowTableRules.RIGHT_FORWARD + 0.83
-- The photo camera's body: its box, that box's middle over the floor, and where it may stand beside the tub (the tub's
-- frame: studs to the side, nearest the tub last, and back from its old spot's Z).
WashNearRules.BODY = Vector3.new(1.6, 1.6, 1.6)
WashNearRules.BODY_UP = 2.4
WashNearRules.SIDES = table.freeze({ 4.5, 4.4, 4.3 }) :: { number }
WashNearRules.BACK = 3
WashNearRules.BACK_STEP = 0.25

-- Is this a phone held sideways?
function WashNearRules.phone(touch: boolean, viewport: Vector2): boolean
	return touch and viewport.Y < WashNearRules.PHONE_BELOW and viewport.X > viewport.Y
end

-- The share of the screen's height kept clear at each side.
function WashNearRules.edge(viewport: Vector2): number
	return if viewport.X / viewport.Y > WashNearRules.LONG
		then WashNearRules.EDGE_LONG
		else WashNearRules.EDGE
end

-- Studs from the middle of the view to its kept side edge, `depth` studs from the camera.
local function half(depth: number, fov: number, viewport: Vector2): number
	local share = viewport.X / viewport.Y - 2 * WashNearRules.edge(viewport)
	return share * math.tan(math.rad(fov) / 2) * depth
end

-- How far the view slides right, with the cat `distance` studs off, so the table's outer stand is on the screen.
function WashNearRules.pan(distance: number, fov: number, viewport: Vector2): number
	local room = half(distance - WashNearRules.TABLE_NEAR, fov, viewport)
	return math.clamp(WashNearRules.TABLE_OUT - room, 0, BowTableRules.RIGHT_PAN)
end

-- With the cat `distance` studs off, are the table's outer stand and the photo camera's body both on the screen, the
-- camera beside the tub?
function WashNearRules.holds(distance: number, fov: number, viewport: Vector2): boolean
	local sides = WashNearRules.SIDES
	local out = sides[#sides] + WashNearRules.BODY.X / 2
	local room = half(distance - WashNearRules.BODY.Z / 2 + 0.35, fov, viewport)
	return room - WashNearRules.pan(distance, fov, viewport) >= out
end

-- The share of the screen's height a cat whose box is `boxHeight` tall fills, at vertical field of view `fov`; nil when
-- the screen has no room for more than WashScreenRules.FRONT_FILL (the view then stays as it was).
function WashNearRules.fill(boxHeight: number, fov: number, viewport: Vector2): number?
	local least = WashScreenRules.FRONT_FILL
	local steps = math.round((WashNearRules.FILL - least) / WashNearRules.STEP)
	for step = steps, 1, -1 do
		local fill = least + step * WashNearRules.STEP
		if WashNearRules.holds(WashScreenRules.frontDistance(boxHeight, fov, fill), fov, viewport) then
			return fill
		end
	end
	return nil
end

-- How far under the screen's middle his middle sits at `fill`, as a share of the screen's height: the top of his box
-- stays where FRONT_FILL and FRONT_DROP put it.
function WashNearRules.drop(fill: number): number
	return WashScreenRules.FRONT_DROP + (fill - WashScreenRules.FRONT_FILL) / 2
end

-- The camera body's rectangle on the screen for a photo camera whose foot is at `foot` by the tub `tub`.
function WashNearRules.bodyRect(
	tub: CFrame,
	foot: Vector3,
	eye: CFrame,
	fov: number,
	viewport: Vector2
): PhotoSpotRules.Rect?
	local middle = foot + tub.UpVector * WashNearRules.BODY_UP
	return PhotoSpotRules.rectOf(eye, fov, viewport, middle, tub, WashNearRules.BODY)
end

-- Where the photo camera's foot stands in the world: the spot nearest the player beside the tub `tub` whose body is all
-- on the screen, from `spot` (the old one, in the tub's frame; its X says which side). nil when there is none: the
-- caller asks PhotoSpotRules as before.
function WashNearRules.photoSpot(
	tub: CFrame,
	spot: Vector3,
	eye: CFrame,
	fov: number,
	viewport: Vector2
): Vector3?
	local side = if spot.X < 0 then -1 else 1
	local inside = WashNearRules.edge(viewport) * viewport.Y
	local low = viewport.Y * (1 - WashNearRules.EDGE)
	for back = 0, math.round(WashNearRules.BACK / WashNearRules.BACK_STEP) do
		for _, out in WashNearRules.SIDES do
			local at = Vector3.new(side * out, spot.Y, spot.Z + back * WashNearRules.BACK_STEP)
			local foot = PhotoSpotRules.toWorld(tub, at)
			local rect = WashNearRules.bodyRect(tub, foot, eye, fov, viewport)
			if
				rect
				and rect.x1 >= inside
				and rect.x2 <= viewport.X - inside
				and rect.y2 <= low
			then
				return foot
			end
		end
	end
	return nil
end

return table.freeze(WashNearRules)
