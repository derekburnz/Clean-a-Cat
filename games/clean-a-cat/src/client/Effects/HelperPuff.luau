--!strict
-- HelperPuff: a puff of mud as each step of a helper's wash takes mud off the cat, and a sparkle when the last goes
-- (switch helperPuff, issue 1763, the puff half; Derek 2026-12-04: "shows the cat getting more and more clean with the
-- helper cleaning it"). Gameplay's HelperMudController fades the mud pieces as the helper's bar fills (helperMud) and
-- calls play() once for each step with the pieces it just faded. Mud chunks fall from their middle; the step that
-- leaves no mud ends in a sparkle instead.
--
--   comfort  Reduced Motion and Less sparkle are the Effects module's own (fewer particles); nothing moves the cat
--   reach    only within REACH studs of the camera, so a far plot costs nothing
--
-- Client only and cosmetic: it decides nothing.
--
--   HelperPuff.preset(clean) -> string    pure: the burst for a step (the last step sparkles)
--   HelperPuff.play(pieces, clean)        a burst at the middle of `pieces` (the mud models just faded)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local HelperPuff = {}

HelperPuff.FLAG = "helperPuff"
HelperPuff.REACH = 120 -- studs from the camera
HelperPuff.MUD = "mudChunks"
HelperPuff.CLEAN = "revealSparkle"

function HelperPuff.preset(clean: boolean): string
	return if clean then HelperPuff.CLEAN else HelperPuff.MUD
end

local LiveFlags: any = nil
local Effects: any = nil

function HelperPuff.play(pieces: { Model }, clean: boolean)
	if LiveFlags == nil then
		LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
	end
	if not LiveFlags.isOn(HelperPuff.FLAG) or #pieces == 0 then
		return
	end
	local sum, count = Vector3.zero, 0
	for _, piece in pieces do
		if piece:IsDescendantOf(Workspace) then
			sum += (piece:GetBoundingBox()).Position
			count += 1
		end
	end
	if count == 0 then
		return
	end
	local at = sum / count
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - at).Magnitude > HelperPuff.REACH then
		return
	end
	if Effects == nil then
		Effects = require(script.Parent) :: any
	end
	Effects.burst(HelperPuff.preset(clean), at)
end

return HelperPuff
