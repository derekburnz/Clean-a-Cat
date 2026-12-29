--!strict
-- HandDryer (switch handDryer, issue 3177; Shared.DryStepRules has the rule and the numbers): the hand Blow Dryer
-- beside the cat in the tub for the wash's dry. A copy of Model's CleanACat_Tool_Dryer is held to the right of the
-- screen, over the cat, its nozzle aimed at his middle, waving a little as a hand would; Moments.DryStart and DryStop
-- run the dryer's hum (AudioController) and its warm air from the tool's Air attachment (EffectsController).
-- Client only and cosmetic, like Spa/ToolOnCat's tool: the copy is anchored, never collides or catches
-- a ray, and is marked as the wash's own so the wash screen's room never hides it. Nothing is sent or saved.
--
--   HandDryer.run(cat, seconds) -> boolean   dries `cat` for `seconds` and yields until it is over; false at once,
--                                            with no wait, when the tool's model is not in the game
--   HandDryer.stop()                         takes the dryer away now (a reset, a new wash)
--   HandDryer.wait(cat) -> boolean           (switch dryHold, issue 3327) the dryer waits beside `cat`, silent, for
--                                            the player's press; false when the tool's model is not in the game
--   HandDryer.blow(spot)                     the waiting dryer blows at `spot` (the press on or beside the cat): it
--                                            comes over to it, hum and air start; nil stops the air and it goes back
--   HandDryer.side() -> number               (toolSides) the side it is held on: 1 the screen's right, -1 the left
--   HandDryer.hold(side)                     (ownerSpectateWash, issue 4754) held on that side whatever the press says:
--                                            the owner's copy of a dryer that a watched player holds
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local DryStepRules = require(Shared:WaitForChild("DryStepRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))
local ToolSideRules = require(Shared:WaitForChild("ToolSideRules"))
local WashScreenRules = require(Shared:WaitForChild("WashScreenRules"))
local WashToolRules = require(Shared:WaitForChild("WashToolRules"))

local HandDryer = {}

type Held = {
	model: Model,
	follow: RBXScriptConnection?,
	cat: Model,
	blowing: boolean, -- DryStart has fired and DryStop has not
	spot: Vector3?, -- (dryHold) where the player's press is, while it blows
	at: Vector3?, -- (dryHold) the mouth now, eased toward where it should be
	side: number, -- (toolSides, issue 3736) 1 on the screen's right of the spot, -1 on its left
	led: boolean?, -- (ownerSpectateWash, issue 4754) the side was told (HandDryer.hold): the press does not change it
}

local held: Held? = nil
local warned = false

-- (switch dryerLevels, issue 4729) An upgrade counts only while the Tools board is on, as in ScrubController.
local function owns(id: string): boolean
	return LiveFlags.isOn("toolsBoard")
		and Players.LocalPlayer:GetAttribute(ToolRules.ATTRIBUTE_PREFIX .. id) == true
end

-- A copy of the tool, set up like ToolOnCat's: never waits for the asset, which is in long before the first wash.
local function copy(): (Model?, Attachment?)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	-- (dryerLevels) the model of the player's Blow Dryer level; the plain dryer at level 1
	local name = WashToolRules.dryer(owns, LiveFlags.isOn, function(each: string): boolean
		return assets ~= nil and assets:FindFirstChild(each) ~= nil
	end)
	local asset = if assets then assets:FindFirstChild(name) else nil
	if not (asset and asset:IsA("Model")) then
		if not warned then
			warned = true
			warn(`HandDryer: ReplicatedStorage.Assets.{name} is missing`)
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
			warn(`HandDryer: {name} has no Attachment "{DryStepRules.AIR}"`)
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
	if was.blowing then
		Moments.DryStop:Fire(was.cat)
	end
	was.model:Destroy()
end

-- The dryer beside `cat`, placed every frame; nil when the tool is not in the game.
local function show(cat: Model): Held?
	HandDryer.stop()
	local model, air = copy()
	if model == nil or air == nil then
		return nil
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
	-- (switch drySlow, issue 3495) while it blows at the press it circles a little, as a hand moves a dryer
	local function wobble(camera: Camera, reach: number): Vector3
		local side, up = DryStepRules.wobble(
			os.clock() - began,
			still or not LiveFlags.isOn(DryStepRules.SLOW_FLAG)
		)
		local size = math.max(reach, DryStepRules.MIN_HALF)
		return camera.CFrame.RightVector * (side * size) + camera.CFrame.UpVector * (up * size)
	end
	local function place()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local toCamera = camera.CFrame.Position - middle
		if toCamera.Magnitude < 0.01 then
			return
		end
		local now = held
		local spot = if now and now.model == model then now.spot else nil
		-- (switch toolSides, issue 3736) held on the side of him the press is on, not always on his right
		local right = camera.CFrame.RightVector
		if now and now.model == model and LiveFlags.isOn(ToolSideRules.FLAG) then
			if spot and not now.led then
				now.side = ToolSideRules.side((spot - middle):Dot(right), half, now.side)
			end
			right = ToolSideRules.right(right, now.side)
		end
		local mouth = if spot
			then DryStepRules.blowMouth(spot, half, right, toCamera.Unit) + wobble(camera, half)
			else DryStepRules.mouth(
				middle,
				half,
				right,
				toCamera.Unit,
				os.clock() - began,
				-- (dryHold) it waits still, and waves only while it blows by itself
				still or (now ~= nil and now.model == model and not now.blowing)
			)
		if now and now.model == model and now.at then
			-- (dryHold) it comes over to the press and goes back, never jumps
			mouth = (now.at :: Vector3):Lerp(mouth, 0.25)
			now.at = mouth
		end
		model:PivotTo(CFrame.lookAt(mouth, spot or middle) * fromMouth)
	end
	place()
	model.Parent = Workspace
	local now: Held =
		{ model = model, follow = nil, cat = cat, blowing = false, spot = nil, at = nil, side = 1 }
	held = now
	-- after the camera each frame, so the dryer keeps its place on the screen while the wash view eases
	now.follow = RunService.RenderStepped:Connect(place)
	-- (issue 5101) the dryer goes with its cat, however the wash ends: given up, or the spa drawn again
	cat.Destroying:Once(function()
		if held == now then
			HandDryer.stop()
		end
	end)
	return now
end

function HandDryer.wait(cat: Model): boolean
	local now = show(cat)
	if now == nil then
		return false
	end
	local air = now.model:FindFirstChild(DryStepRules.AIR, true)
	now.at = if air and air:IsA("Attachment") then (air :: Attachment).WorldPosition else nil
	return true
end

function HandDryer.blow(spot: Vector3?)
	local now = held
	if now == nil then
		return
	end
	now.spot = spot
	if spot ~= nil and not now.blowing then
		now.blowing = true
		Moments.DryStart:Fire(now.cat, now.model)
	elseif spot == nil and now.blowing then
		now.blowing = false
		Moments.DryStop:Fire(now.cat)
	end
end

function HandDryer.side(): number
	local now = held
	return if now then now.side else 1
end

function HandDryer.hold(side: number)
	local now = held
	if now then
		now.side, now.led = side, true
	end
end

function HandDryer.run(cat: Model, seconds: number): boolean
	local now = show(cat)
	if now == nil then
		return false
	end
	now.blowing = true
	Moments.DryStart:Fire(cat, now.model)
	task.wait(seconds)
	if held == now then
		HandDryer.stop()
	end
	return true
end

return HandDryer
