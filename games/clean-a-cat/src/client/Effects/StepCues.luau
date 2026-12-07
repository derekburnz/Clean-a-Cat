--!strict
-- StepCues: two small cues for the newer wash steps (switch stepCues; Gameplay-Engineer's asks from issues 1721 and
-- 1752). Client only and cosmetic.
--   perfume  each Moments.PerfumeSpritz(cat, point) (rareSteps: about every 0.4 s while the player spritzes an Epic
--            or Legendary cat) puffs a little pink mist where the finger holds (Presets perfumeMist)
--   wrong    each PickTool.wrong(step) (pickTool: a tap on the wrong tool at the side table) plays the soft "not yet"
--            sound (cue notYet, the refused-ask sound, Derek's yes on 2026-12-06), never more than once in its gap
--
--   StepCues.start(isOn)   binds once
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StepCues = {}

StepCues.FLAG = "stepCues"
StepCues.MIST = "perfumeMist"
StepCues.WRONG_CUE = "notYet"

function StepCues.start(isOn: () -> boolean)
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Moments = require(Shared:WaitForChild("Moments")) :: any
	local Effects = require(script.Parent) :: any
	local Client: Instance = script.Parent.Parent :: Instance
	local Audio = require(Client:WaitForChild("Audio")) :: any
	if Moments.PerfumeSpritz then
		Moments.PerfumeSpritz:Connect(function(_cat: Model, point: Vector3)
			if isOn() and typeof(point) == "Vector3" then
				Effects.burst(StepCues.MIST, point)
			end
		end)
	end
	local spa = Client:FindFirstChild("Spa")
	local module = if spa then spa:FindFirstChild("PickTool") else nil
	if module and module:IsA("ModuleScript") then
		local ok, PickTool = pcall(require, module)
		if ok and type(PickTool) == "table" and (PickTool :: any).wrong then
			(PickTool :: any).wrong:Connect(function()
				if isOn() then
					pcall(function()
						Audio.play(StepCues.WRONG_CUE)
					end)
				end
			end)
		end
	end
end

return StepCues
