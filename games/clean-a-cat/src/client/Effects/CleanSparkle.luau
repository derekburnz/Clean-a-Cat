--!strict
-- CleanSparkle: the light sparkles as a cat comes clean, where they can be seen (switch cleanSparkle, issue 5054).
-- `revealSparkle` started in the middle of the cat's body: by the time a sparkle was out of the fur it had shrunk and
-- faded to nothing. Here the burst starts just outside the cat's box on the camera's side and flies out toward the
-- camera and to the sides, never back into the cat, with bigger gold sparkles.
--
-- Used as the player's cat comes clean (EffectsController) and at a helper's last step of mud (HelperPuff). Not as a
-- washed cat vanishes from the tub (CatWalkOut): the bubble screen and the card cover that moment (seen in Studio).
-- Client only and cosmetic: it decides nothing.
--
--   CleanSparkle.exit(dir, half) -> number        pure: studs from a box's middle to its side along the unit `dir`
--   CleanSparkle.play(box, size, preset) -> boolean   the burst; false with the switch off (the caller plays the old one)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CleanSparkle = {}

CleanSparkle.FLAG = "cleanSparkle"
CleanSparkle.NEAR = "cleanSparkle" -- the wash close-up, 6.5 to 9 studs from the cat
CleanSparkle.FAR = "cleanSparkleFar" -- a tub seen from the player's own camera
CleanSparkle.CLEAR = 0.2 -- studs outside the box

function CleanSparkle.exit(dir: Vector3, half: Vector3): number
	local function along(d: number, h: number): number
		return if math.abs(d) > 1e-4 then h / math.abs(d) else math.huge
	end
	return math.min(along(dir.X, half.X), along(dir.Y, half.Y), along(dir.Z, half.Z))
end

local LiveFlags: any = nil
local Effects: any = nil

function CleanSparkle.play(box: CFrame, size: Vector3, preset: string): boolean
	if LiveFlags == nil then
		LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
	end
	local camera = Workspace.CurrentCamera
	if not LiveFlags.isOn(CleanSparkle.FLAG) or camera == nil then
		return false
	end
	local to = camera.CFrame.Position - box.Position
	if to.Magnitude < 0.1 then
		return false
	end
	if Effects == nil then
		Effects = require(script.Parent) :: any
	end
	local dir = to.Unit
	local out = CleanSparkle.exit(box:VectorToObjectSpace(dir), size / 2) + CleanSparkle.CLEAR
	local at = box.Position + dir * math.min(out, to.Magnitude / 2)
	-- the emitter fires along +Y, so +Y is turned to the camera
	Effects.burstFrom(preset, CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0))
	return true
end

return CleanSparkle
