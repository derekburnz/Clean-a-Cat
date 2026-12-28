--!strict
-- FaceFrontRules (switch faceFront, issue 4695; Derek 2026-12-25: "sometimes during wash cats get stuck on an
-- angle"): at the start of every wash step, and for the photo, the cat in the tub faces the way his seat faces, which
-- is the camera.
--
-- The cause: ScrubController kept a running sum of his turns (sideYaw) and turned him back by that sum as he shook at
-- a step's end. The sum belonged to the visit, not to the cat. A cat given up, or swapped for a new one, while he was
-- turned left his sum behind. The next cat sat down facing the front, was "turned back" by it at the end of his scrub,
-- and stood at that angle for the rest of his wash, the photo too: every later turn went out from there and back to
-- there. With the switch on the turn back is measured from how he really stands, so nothing left over can count, and
-- whatever else turned him is put right at the next step.
--
-- The foam turns him three quarters of the way round (FoamTurnRules) and the rinse began there, on his side. With the
-- switch on he comes round the last quarter to the front as the rinse starts.
-- A second way he sat at an angle (the Studio look of 2026-12-28: cats with 7 patches of mud sat 45 degrees off until they
-- were scrubbed): the scrub's look for a clean side was taken from the camera while it still glided in from where the
-- player stood. With the switch on it is taken from the close-up's own shot (ScrubController.eye).
-- Pure: ScrubController.faceFront turns him; tests/specs/FaceFrontRules.spec.luau covers this.
local FaceFrontRules = {}

FaceFrontRules.FLAG = "faceFront"
FaceFrontRules.SLACK = math.rad(1) -- this near the front he is left alone

-- Whether he is put to the front as the wash moves on to `stage`: at every one the player works or looks at him in.
-- Not with no cat to wash, nor once the photo is taken and he is on his way out.
function FaceFrontRules.at(stage: string): boolean
	return stage ~= "waiting" and stage ~= "done"
end

-- The smallest turn (radians about the up axis, as CFrame.Angles(0, yaw, 0) turns) that takes `look`, where he faces,
-- to `front`. 0 when he faces it already, or when either points straight up or down or is no direction at all.
function FaceFrontRules.yawTo(look: Vector3, front: Vector3): number
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local flatFront = Vector3.new(front.X, 0, front.Z)
	if not (flatLook.Magnitude > 1e-3 and flatFront.Magnitude > 1e-3) then
		return 0
	end
	-- CFrame.Angles(0, yaw, 0) moves a direction at angle atan2(z, x) to that angle minus yaw.
	local yaw = math.atan2(flatLook.Z, flatLook.X) - math.atan2(flatFront.Z, flatFront.X)
	yaw = (yaw + math.pi) % (2 * math.pi) - math.pi
	return if math.abs(yaw) <= FaceFrontRules.SLACK then 0 else yaw
end

return table.freeze(FaceFrontRules)
