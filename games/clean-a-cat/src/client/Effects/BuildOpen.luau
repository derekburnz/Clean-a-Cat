--!strict
-- BuildOpen: the finish of a build that opens a closed off spot (switch doorOpens, issue 4299). Derek, 2026-12-24:
-- "the building animation for cat hotel shows the construction wall being put up for this case it should be taken down
-- and open up door".
--
-- Why it went up: finishEvery (issue 4159) drops in a copy of whatever stands at the build's place at the tap, and at
-- the back door that is the building site: a shut door with caution tape, planks, pots and a ladder.
--
-- Here the same site is taken down inside BuildScene's own scene and time: its pieces come off from the top, tip
-- towards the room, fall to the floor and fade, a group at a time with dust and a thud; then the bare door swings
-- open into the hotel's side and fades, for the open doorway has no leaf (issue 3574). The server's own open doorway
-- is in sight from the moment it stands, behind the scene's copy, so whatever cuts the scene short leaves it open.
--
-- Client only and cosmetic. BuildScene calls it; it changes nothing outside the folder it is given.
--
--   BuildOpen.fall(t, i, n) -> number                 pure: group i of n of the site (1 the first off): 0 still up, 1 gone
--   BuildOpen.fallOffset(u, height, toward) -> Vector3   pure: where a piece `height` studs up is, u of the way down
--   BuildOpen.fade(u) -> number                       pure: how see-through it is then
--   BuildOpen.swing(t) -> number                      pure: degrees the door has swung, 0 to OPEN_DEGREES
--   BuildOpen.leafFade(t) -> number                   pure: how see-through the door is
--   BuildOpen.hinge(slab, knobX) -> (number, number)  pure: the hinge's x beside the door's middle, and which way it turns
--   BuildOpen.make(site, open, toward) -> Opening?    the copy `site` sorted into site, door and frame
--   opening.step(t, landed)                           moves it to t seconds into the work; landed(at, part) per group
--   opening.frameGone()                               the real doorway stands: the copy's own frame goes
local BuildOpen = {}

BuildOpen.FLAG = "doorOpens"
BuildOpen.DOWN = 1.75 -- seconds the whole site takes to come down
BuildOpen.FALL = 0.5 -- seconds one piece takes
BuildOpen.OUT = 1.8 -- studs a piece comes away from the door
BuildOpen.HOP = 0.7 -- studs it lifts before it falls
BuildOpen.FADE_FROM = 0.6 -- share of its fall at which it starts to fade
BuildOpen.SWING_AT = 1.8 -- seconds into the work the door starts to open
BuildOpen.SWING = 0.95 -- seconds it takes
BuildOpen.OPEN_DEGREES = 90
BuildOpen.LEAF_FADE = 0.35 -- seconds the open door takes to fade
BuildOpen.SAME = 0.05 -- studs: a piece this near one of the open doorway's, and its size, is the frame

local SITE_SUFFIX = "_Decor" -- the pieces of the building site; the rest is the door and its frame

function BuildOpen.fall(t: number, i: number, n: number): number
	local step = if n > 1 then (BuildOpen.DOWN - BuildOpen.FALL) / (n - 1) else 0
	return math.clamp((t - (i - 1) * step) / BuildOpen.FALL, 0, 1)
end

function BuildOpen.fallOffset(u: number, height: number, toward: Vector3): Vector3
	local c = math.clamp(u, 0, 1)
	local up = BuildOpen.HOP * 4 * c * (1 - c) - math.max(height, 0) * c * c
	return toward * (BuildOpen.OUT * c) + Vector3.new(0, up, 0)
end

function BuildOpen.fade(u: number): number
	return math.clamp((u - BuildOpen.FADE_FROM) / (1 - BuildOpen.FADE_FROM), 0, 1)
end

function BuildOpen.swing(t: number): number
	local u = math.clamp((t - BuildOpen.SWING_AT) / BuildOpen.SWING, 0, 1)
	return BuildOpen.OPEN_DEGREES * u * u * (3 - 2 * u)
end

function BuildOpen.leafFade(t: number): number
	return math.clamp((t - BuildOpen.SWING_AT - BuildOpen.SWING) / BuildOpen.LEAF_FADE, 0, 1)
end

-- The hinge is on the side away from the knob, half the door's thickness in from its edge, so the open door lies
-- beside the opening's jamb and not in it. The turn is towards +Z of the doorway, the hotel's side.
function BuildOpen.hinge(slab: Vector3, knobX: number): (number, number)
	local side = if knobX > 0 then -1 else 1
	return side * (slab.X - slab.Z) / 2, side
end

export type Opening = {
	groups: number,
	step: (t: number, landed: (Vector3, BasePart) -> ()) -> (),
	frameGone: () -> (),
}

local function volume(size: Vector3): number
	return size.X * size.Y * size.Z
end

-- `site`: a scenery copy of the shut door with its building site, in place; `open`: the open doorway's asset, whose
-- pieces are the frame both have. nil when the copy has no door to open.
function BuildOpen.make(site: Model, open: Model, toward: Vector3): Opening?
	local BuildMoment = require(script.Parent:WaitForChild("BuildMoment"))
	local pivot = site:GetPivot()
	local openPivot = open:GetPivot()
	local frameSpots: { { at: Vector3, size: Vector3 } } = {}
	for _, d in open:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(
				frameSpots,
				{ at = openPivot:PointToObjectSpace(d.Position), size = d.Size }
			)
		end
	end
	local function isFrame(part: BasePart): boolean
		local at = pivot:PointToObjectSpace(part.Position)
		for _, spot in frameSpots do
			if
				(spot.at - at).Magnitude < BuildOpen.SAME
				and (spot.size - part.Size).Magnitude < BuildOpen.SAME
			then
				return true
			end
		end
		return false
	end

	local pieces: { BasePart } = {}
	local leaf: { BasePart } = {}
	local frame: { BasePart } = {}
	local origin: { [BasePart]: CFrame } = {}
	local see: { [BasePart]: number } = {}
	for _, d in site:GetDescendants() do
		if d:IsA("BasePart") then
			local part = d :: BasePart
			if part.Transparency < 0.99 then
				origin[part] = part.CFrame
				see[part] = part.Transparency
				if string.sub(part.Name, -#SITE_SUFFIX) == SITE_SUFFIX then
					table.insert(pieces, part)
				elseif isFrame(part) then
					table.insert(frame, part)
				else
					table.insert(leaf, part)
				end
			end
		end
	end
	if #leaf == 0 then
		return nil
	end
	table.sort(pieces, function(a: BasePart, b: BasePart)
		return a.Position.Y > b.Position.Y
	end)
	local slab, knob = leaf[1], leaf[1]
	for _, p in leaf do
		if volume(p.Size) > volume(slab.Size) then
			slab = p
		end
		if volume(p.Size) < volume(knob.Size) then
			knob = p
		end
	end
	local middle = pivot:PointToObjectSpace(slab.Position)
	local hingeX, way =
		BuildOpen.hinge(slab.Size, pivot:PointToObjectSpace(knob.Position).X - middle.X)
	local hinge = pivot * CFrame.new(middle.X + hingeX, 0, middle.Z)
	local spans = BuildMoment.groups(#pieces)
	local down: { boolean } = {}
	local lastTurn = -1
	local lastFade = -1

	local function step(t: number, landed: (Vector3, BasePart) -> ())
		for j, span in spans do
			local u = BuildOpen.fall(t, j, #spans)
			if u > 0 and not down[j] then
				local gone = BuildOpen.fade(u)
				for k = span[1], span[2] do
					local part = pieces[k]
					local at = origin[part]
					local height = at.Position.Y - pivot.Position.Y - part.Size.Y / 2
					part.CFrame = at + BuildOpen.fallOffset(u, height, toward)
					part.Transparency = see[part] + (1 - see[part]) * gone
				end
				if u >= 1 then
					down[j] = true
					local first = pieces[span[1]]
					local at = first.Position
					landed(Vector3.new(at.X, pivot.Position.Y, at.Z), first)
				end
			end
		end
		local turn = BuildOpen.swing(t)
		if turn ~= lastTurn then
			lastTurn = turn
			local turned = hinge * CFrame.Angles(0, math.rad(turn * way), 0)
			for _, part in leaf do
				part.CFrame = turned * hinge:ToObjectSpace(origin[part])
			end
		end
		local fade = BuildOpen.leafFade(t)
		if fade ~= lastFade then
			lastFade = fade
			for _, part in leaf do
				part.Transparency = see[part] + (1 - see[part]) * fade
			end
		end
	end
	return {
		groups = #spans,
		step = step,
		frameGone = function()
			for _, part in frame do
				part.Transparency = 1
			end
		end,
	}
end

return BuildOpen
