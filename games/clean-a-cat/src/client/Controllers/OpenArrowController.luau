--!strict
-- OpenArrowController: the opening's edge arrow (switch openArrow, issue 3837, OpenArrowRules). While the next thing
-- to walk to is off the screen, a yellow arrow (the guide's Pointer picture, as UI/GuideArrow draws it) sits at the
-- screen's edge on its side and points toward it, nudging that way:
--   * "Take him to the tub" in the opening: the tub (OpeningController.leadSpot)
--   * "Take the cat" with a cat waiting at the counter: that cat (CarryController.takePoint, the one the Take button
--     and the finger name)
--   * "Put the cat in the tub" with a cat in the arms: the tub (CarryController.tubPoint)
--   * (switch secondTake, issue 4725) the second customer's cat, while its big arrow may show
--     (FirstTakeController.leadSpot)
-- "Take the cat" and the tub only while the guide is on its list's first goal (OpenArrowRules.early). The moment the
-- target is on the screen the arrow goes and the show-how finger or the floor trail takes over. It hides while a
-- window is open.
-- (switch arrowClear, issue 3884) It keeps off every HUD button and word, never lies on a paid offer
-- (ArrowClearRules.nudge), and waits while the guide's arrow shows; the task finger waits for it (UI/ArrowRoom).
-- It only shows: no remote, no touch taken, and it never turns the camera or moves the player.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrowClearRules = require(Shared:WaitForChild("ArrowClearRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local GuideRules = require(Shared:WaitForChild("GuideRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OpenArrowRules = require(Shared:WaitForChild("OpenArrowRules"))

local ArrowRoom = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("ArrowRoom"))
local Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort"))
local Icons =
	require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("Icons"))
local Kit = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Kit"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local OpenArrowController = {}

local ORDER = 29 -- just under UI/GuideArrow's layer (30): over the HUD, under the windows' arrow

local player = Players.LocalPlayer
local carry: any = nil
local opening: any = nil
local take: any = nil -- FirstTakeController

type Parts = { layer: ScreenGui, holder: Frame, picture: GuiObject? }
local parts: Parts? = nil
local stepping: RBXScriptConnection? = nil

local function build(): Parts?
	if parts then
		return parts
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local layer = Instance.new("ScreenGui")
	layer.Name = "CleanACat_OpenArrow"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true -- viewport pixels, as the camera gives them
	layer.DisplayOrder = ORDER
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local holder = Instance.new("Frame")
	holder.Name = "Arrow"
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.Visible = false
	holder.Parent = layer
	local picture = Icons.draw("Pointer", holder) -- points left at Rotation 0
	layer.Parent = playerGui
	parts = { layer = layer, holder = holder, picture = picture }
	return parts
end

-- Where the arrow leads now, or nil.
local function target(): Vector3?
	local lead: any = if opening then opening.leadSpot() else nil
	if typeof(lead) == "Vector3" then
		return lead
	end
	local nextCat: any = if take then take.leadSpot() else nil
	if typeof(nextCat) == "Vector3" then
		return nextCat
	end
	if carry == nil or not OpenArrowRules.early(player:GetAttribute(GuideRules.AT_ATTRIBUTE)) then
		return nil
	end
	local where = player:GetAttribute(CarryRules.ATTRIBUTE)
	local spot: any = nil
	if where == CarryRules.DOOR then
		spot = carry.takePoint()
	elseif where == CarryRules.ARMS then
		spot = carry.tubPoint()
	end
	return if typeof(spot) == "Vector3" then spot else nil
end

-- (arrowClear) what the arrow keeps off, read every ArrowRoom.EVERY seconds
local zones: { ArrowClearRules.Zone } = {}
local zonesAt = -math.huge

-- (arrowClear) The arrow's middle, wanted at `middle` (viewport px), in the layer's own px and clear of the HUD; nil
-- when only a paid offer is left to stand on. `swing`: how far it nudges.
local function clearSpot(
	p: Parts,
	middle: Vector2,
	view: Vector2,
	box: number,
	swing: number,
	gap: number
): Vector2?
	local origin = ArrowRoom.origin(p.layer)
	local now = os.clock()
	if now - zonesAt >= ArrowRoom.EVERY then
		zonesAt = now
		zones = ArrowRoom.hud()
		for _, zone in zones do
			zone.min -= origin
			zone.max -= origin
		end
	end
	-- a notch moves the layer in from the screen's corner
	local corner = origin + GuiService:GetGuiInset()
	local half = Vector2.one * (box / 2 + swing)
	local room = p.layer.AbsoluteSize
	local low = if UserInputService.TouchEnabled
		then OpenArrowRules.BOTTOM
		else OpenArrowRules.BOTTOM_PAD
	return ArrowClearRules.nudge(
		middle - corner,
		half,
		zones,
		Vector2.new(half.X, view.Y * OpenArrowRules.TOP),
		Vector2.new(room.X - half.X, view.Y * (1 - low)),
		gap
	)
end

local function draw()
	local p = parts
	if p == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local ok, spot = pcall(target)
	if
		not ok
		or spot == nil
		or camera == nil
		or UI.anyWindowOpen()
		or not ArrowRoom.free("edge")
	then
		p.holder.Visible = false
		return
	end
	local view = camera.ViewportSize
	local at, angle = OpenArrowRules.place(
		camera.CFrame:PointToObjectSpace(spot),
		view,
		camera.FieldOfView,
		UserInputService.TouchEnabled
	)
	if at == nil or angle == nil then
		p.holder.Visible = false
		return
	end
	local scale = Kit.screenScale()
	local box = OpenArrowRules.SIZE * scale
	local nudge = 0
	if not Comfort.reducedMotion() then
		local wave = 0.5 - 0.5 * math.cos(os.clock() / OpenArrowRules.NUDGE_SECONDS * 2 * math.pi)
		nudge = wave * OpenArrowRules.NUDGE * scale
	end
	local rad = math.rad(angle)
	local toward = Vector2.new(math.cos(rad), math.sin(rad))
	-- the tip sits on the edge point; the box's middle half a box back from it, nudging toward the target
	local middle = at - toward * (box / 2 - nudge)
	if ArrowRoom.on() then
		local swing = OpenArrowRules.NUDGE * scale
		local rest =
			clearSpot(p, at - toward * (box / 2), view, box, swing, ArrowClearRules.GAP * scale)
		if rest == nil then
			p.holder.Visible = false
			return
		end
		middle = rest + toward * nudge
	end
	p.holder.Size = UDim2.fromOffset(box, box)
	p.holder.Position = UDim2.fromOffset(middle.X, middle.Y)
	if p.picture then
		p.picture.Rotation = angle - 180 -- the Pointer picture points left
	end
	p.holder.Visible = true
end

local function place()
	draw()
	ArrowRoom.take("edge", parts ~= nil and parts.holder.Visible)
end

local function refresh()
	local on = LiveFlags.isOn(OpenArrowRules.FLAG)
	if on and stepping == nil then
		if build() == nil then
			return
		end
		stepping = RunService.RenderStepped:Connect(place)
	elseif not on and stepping then
		stepping:Disconnect()
		stepping = nil
		if parts then
			parts.holder.Visible = false
		end
		ArrowRoom.take("edge", false)
	end
end

function OpenArrowController.Init(controllers: { [string]: any })
	carry = controllers.CarryController
	opening = controllers.OpeningController
	take = controllers.FirstTakeController
end

function OpenArrowController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. OpenArrowRules.FLAG)
		:Connect(refresh)
	refresh()
end

return OpenArrowController
