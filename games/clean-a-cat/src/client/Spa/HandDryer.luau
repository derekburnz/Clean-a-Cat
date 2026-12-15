--!strict
-- HandDryer (switch handDryer, issue 3177; Shared.DryStepRules has the rule and the numbers): the hand Blow Dryer
-- beside the cat in the tub for the wash's dry. A copy of Model's CleanACat_Tool_Dryer is held to the right of the
-- screen, over the cat, its nozzle aimed at his middle, waving a little as a hand would; Moments.DryStart and DryStop
-- run the dryer's hum (AudioController) and its warm air from the tool's Air attachment (EffectsController, switch
-- dryEffects). Client only and cosmetic, like Spa/ToolOnCat's tool: the copy is anchored, never collides or catches
-- a ray, and is marked as the wash's own so the wash screen's room never hides it. Nothing is sent or saved.
--
--   HandDryer.run(cat, seconds) -> boolean   dries `cat` for `seconds` and yields until it is over; false at once,
--                                            with no wait, when the tool's model is not in the game
--   HandDryer.stop()                         takes the dryer away now (a reset, a new wash)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local DryStepRules = require(Shared:WaitForChild("DryStepRules"))
local Moments = require(Shared:WaitForChild("Moments"))
local WashScreenRules = require(Shared:WaitForChild("WashScreenRules"))

local HandDryer = {}

type Held = {
	model: Model,
	follow: RBXScriptConnection?,
	cat: Model,
}

local held: Held? = nil
local warned = false

-- A copy of the tool, set up like ToolOnCat's: never waits for the asset, which is in long before the first wash.
local function copy(): (Model?, Attachment?)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(DryStepRules.TOOL) else nil
	if not (asset and asset:IsA("Model")) then
		if not warned then
			warned = true
			warn(`HandDryer: ReplicatedStorage.Assets.{DryStepRules.TOOL} is missing`)
		end
		return nil, nil
	end
	local model = asset:Clone() :: Model
	model:ScaleTo(DryStepRules.SCALE)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
			part.Massless = true
		elseif item:IsA("Script") or item:IsA("LocalScript") then
			item:Destroy() -- our own models ship none; a copy never runs code
		end
	end
	model:SetAttribute(WashScreenRules.OWN_ATTRIBUTE, true) -- (washToolSeen) the wash screen's own, never hidden
	local air = model:FindFirstChild(DryStepRules.AIR, true)
	if not (air and air:IsA("Attachment")) then
		model:Destroy()
		if not warned then
			warned = true
			warn(`HandDryer: {DryStepRules.TOOL} has no Attachment "{DryStepRules.AIR}"`)
		end
		return nil, nil
	end
	return model, air :: Attachment
end

function HandDryer.stop()
	local was = held
	if was == nil then
		return
	end
	held = nil
	if was.follow then
		was.follow:Disconnect()
	end
	-- Always stop the dry, even for a cat that is gone: the hum loops until DryStop.
	Moments.DryStop:Fire(was.cat)
	was.model:Destroy()
end

function HandDryer.run(cat: Model, seconds: number): boolean
	HandDryer.stop()
	local model, air = copy()
	if model == nil or air == nil then
		return false
	end
	-- The tool as Model drew it: upright, its grip down, the air along the Air attachment's +Y. `drawn` is that pose
	-- as a frame at the nozzle's mouth looking along the air; moving that frame moves the whole tool with it.
	local mouthNow = air.WorldCFrame
	local drawn = CFrame.lookAlong(mouthNow.Position, mouthNow.UpVector)
	local fromMouth = drawn:ToObjectSpace(model:GetPivot())
	local still = Comfort.reducedMotion()
	local began = os.clock()
	-- measured once: he shakes his fur out while he dries, and the dryer must not shake with his box
	local box, size = cat:GetBoundingBox()
	local middle = box.Position
	local half = math.max(size.X, size.Y, size.Z) / 2
	local function place()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local toCamera = camera.CFrame.Position - middle
		if toCamera.Magnitude < 0.01 then
			return
		end
		local mouth = DryStepRules.mouth(
			middle,
			half,
			camera.CFrame.RightVector,
			toCamera.Unit,
			os.clock() - began,
			still
		)
		model:PivotTo(CFrame.lookAt(mouth, middle) * fromMouth)
	end
	place()
	model.Parent = Workspace
	local now: Held = { model = model, follow = nil, cat = cat }
	held = now
	-- after the camera each frame, so the dryer keeps its place on the screen while the wash view eases
	now.follow = RunService.RenderStepped:Connect(place)
	Moments.DryStart:Fire(cat, model)
	task.wait(seconds)
	if held == now then
		HandDryer.stop()
	end
	return true
end

return HandDryer
