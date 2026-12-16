--!strict
-- ReadyBang: the one red "!" for town stands (ReadyBangViewRules, issue 2339; Cat Cafe's UI/Components/ReadyBang). A
-- BillboardGui made on this device only, so only this player sees theirs, hung on the stand's BangAnchor attachment
-- (or over the model's top when it has none). With walkUpStands on it bobs 1 stud every 2 seconds and holds still
-- with Reduced Motion. With softMarks on (issue 3301) it is about half the size, rose red, bobs slowly and a little,
-- and is seen from less far. Every stand calls it with one line:
--
--   ReadyBang.set(model, want)   shows or hides `model`'s "!" (want: a real reward waits there for this player)
--
-- Roblox terms: a BillboardGui is 2D UI drawn at a point in the 3D world, always facing the camera; its Adornee is
-- the attachment it hangs from.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ReadyBangViewRules = require(Shared:WaitForChild("ReadyBangViewRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local WalkUpRules = require(Shared:WaitForChild("WalkUpRules"))

local Comfort = require(script.Parent:WaitForChild("Comfort"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local ReadyBang = {}

local RED = Color3.fromHex("F0453A")
local SOFT_RED = Color3.fromHex("F27D86") -- (softMarks, issue 3301) a calm rose red
local LOOK_ATTRIBUTE = "BangLook" -- on the gui: the look it was made with, so a changed look is made again

-- Where the "!" hangs on `model`: its BangAnchor, else its main part lifted over the model's top.
local function anchorOf(model: Model): (Instance?, number)
	local anchor = model:FindFirstChild(ReadyBangViewRules.ANCHOR, true)
	if anchor and anchor:IsA("Attachment") then
		return anchor, 0
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if part == nil then
		return nil, 0
	end
	local box, size = model:GetBoundingBox()
	local top = box.Position.Y + size.Y / 2
	return part, top - (part :: BasePart).Position.Y + ReadyBangViewRules.FALLBACK_OVER
end

local function build(
	holder: Instance,
	lift: number,
	look: ReadyBangViewRules.Look,
	key: string
): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = ReadyBangViewRules.NAME
	gui.Size = UDim2.fromScale(look.studs, look.studs)
	gui.StudsOffsetWorldSpace = Vector3.new(0, lift + look.over, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = look.distance
	gui.Adornee = holder
	gui:SetAttribute(LOOK_ATTRIBUTE, key)
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.Size = UDim2.fromScale(1, 1)
	badge.BackgroundColor3 = if look.soft then SOFT_RED else RED
	badge.Text = "!"
	badge.TextScaled = true
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Font = Kit.FONT
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = badge
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Color3.new(1, 1, 1)
	edge.Thickness = if look.soft then 2 else 3
	edge.Parent = badge
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = badge
	badge.Parent = gui
	if look.bob > 0 then
		local tween = TweenService:Create(
			gui,
			TweenInfo.new(
				look.seconds / 2,
				Enum.EasingStyle.Sine,
				Enum.EasingDirection.InOut,
				-1,
				true
			),
			{ StudsOffset = Vector3.new(0, look.bob, 0) }
		)
		tween:Play()
		gui.Destroying:Connect(function()
			tween:Cancel()
		end)
	end
	gui.Parent = holder
	return gui
end

function ReadyBang.set(model: Model?, want: boolean)
	if model == nil then
		return
	end
	local holder, lift = anchorOf(model)
	local old = if holder then holder:FindFirstChild(ReadyBangViewRules.NAME) else nil
	if not want or holder == nil then
		if old then
			old:Destroy()
		end
		return
	end
	-- (stationLayout, issue 2567) over the stand's floating name when it wears one
	local look = ReadyBangViewRules.look(
		LiveFlags.isOn(WalkUpRules.FLAG),
		Comfort.reducedMotion(),
		LiveFlags.isOn(TownPropRules.LAYOUT_FLAG)
			and model:GetAttribute(TownPropRules.ASSET_ATTRIBUTE) ~= nil,
		LiveFlags.isOn(ReadyBangViewRules.SOFT_FLAG)
	)
	local key = `{look.over}:{look.bob}:{look.studs}`
	if old and old:GetAttribute(LOOK_ATTRIBUTE) == key then
		return
	end
	if old then
		old:Destroy()
	end
	build(holder :: Instance, lift, look, key)
end

return ReadyBang
