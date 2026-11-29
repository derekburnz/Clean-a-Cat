--!strict
-- BuildCheer: a build just finished (issue 1164, switch cheerFx, off by default). Moments.BuildFinished passes the
-- new station or room (CelebrateController); AudioController already plays buildDone on it. This adds the look:
--
--   glow    a soft white Highlight on the new build that fades over GLOW_SECONDS (Effects.glow, inside the tier's
--           Highlight budget)
--   sparks  three small revealSparkle bursts over the top of the build, GAP seconds apart: the middle first, then
--           two top corners
--   range   nothing past RANGE studs from the camera; nothing when the plot itself is passed (the build never showed)
--   comfort Reduced Motion or Less sparkle: the glow only
--
-- Client only and cosmetic: it never moves or changes the build.
--
--   BuildCheer.spots(cframe, size) -> { Vector3 }   pure: where the bursts go over a bounding box
--   BuildCheer.play(build, folder)                   plays it on a built Model inside the plot's stations folder
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent)

local BuildCheer = {}

BuildCheer.GLOW_SECONDS = 1.2
BuildCheer.GAP = 0.15
BuildCheer.RANGE = 120
BuildCheer.ABOVE = 0.6 -- studs over the top of the box
BuildCheer.INSET = 0.3 -- the corner bursts sit this share of the way in from the edges
BuildCheer.PRESET = "revealSparkle"

-- Where the bursts go over a box with centre frame `cframe` and `size`: over the middle, then two opposite top corners
-- pulled in by INSET. In world space.
function BuildCheer.spots(cframe: CFrame, size: Vector3): { Vector3 }
	local top = size.Y / 2 + BuildCheer.ABOVE
	local x = size.X / 2 * (1 - BuildCheer.INSET)
	local z = size.Z / 2 * (1 - BuildCheer.INSET)
	return {
		cframe:PointToWorldSpace(Vector3.new(0, top, 0)),
		cframe:PointToWorldSpace(Vector3.new(-x, top, -z)),
		cframe:PointToWorldSpace(Vector3.new(x, top, z)),
	}
end

function BuildCheer.play(build: Model, folder: string)
	local parent = build.Parent
	if parent == nil or parent.Name ~= folder or not build:IsDescendantOf(Workspace) then
		return
	end
	local camera = Workspace.CurrentCamera
	local cframe, size = build:GetBoundingBox()
	if camera and (camera.CFrame.Position - cframe.Position).Magnitude > BuildCheer.RANGE then
		return
	end
	Effects.glow(build, BuildCheer.GLOW_SECONDS)
	if Effects.reducedMotion() or Effects.lessSparkle() then
		return
	end
	for i, spot in BuildCheer.spots(cframe, size) do
		task.delay((i - 1) * BuildCheer.GAP, function()
			if build.Parent ~= nil then
				Effects.burst(BuildCheer.PRESET, spot)
			end
		end)
	end
end

return BuildCheer
