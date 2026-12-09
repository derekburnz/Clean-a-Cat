--!strict
-- StationTitle: the short name over a town station (StationTitleViewRules; stationLayout, issue 2567). A BillboardGui
-- made on this device only: white Fredoka One words with an ink outline on a soft ink pill, hung on the stand's
-- BangAnchor (or over its top), so it reads from across the square and never hides the sign's picture.
--
--   StationTitle.set(model, text)   shows `text` over `model`, or takes it away with nil
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReadyBangViewRules = require(Shared:WaitForChild("ReadyBangViewRules"))
local StationTitleViewRules = require(Shared:WaitForChild("StationTitleViewRules"))

local Kit = require(script.Parent:WaitForChild("Kit"))

local StationTitle = {}

local TEXT_ATTRIBUTE = "TitleText"

-- Where the name hangs: the stand's BangAnchor, else its main part with the lift to the model's top.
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
	return part, box.Position.Y + size.Y / 2 - (part :: BasePart).Position.Y
end

function StationTitle.set(model: Model, text: string?)
	local old = model:FindFirstChild(StationTitleViewRules.NAME, true)
	if old and old:GetAttribute(TEXT_ATTRIBUTE) == text then
		return
	end
	if old then
		old:Destroy()
	end
	if text == nil then
		return
	end
	local holder, lift = anchorOf(model)
	if holder == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = StationTitleViewRules.NAME
	gui:SetAttribute(TEXT_ATTRIBUTE, text)
	gui.Size = UDim2.fromScale(StationTitleViewRules.width(text), StationTitleViewRules.TALL)
	gui.StudsOffsetWorldSpace =
		Vector3.new(0, lift + StationTitleViewRules.OVER + StationTitleViewRules.TALL / 2, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = StationTitleViewRules.MAX_DISTANCE
	gui.Adornee = holder
	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Kit.INK
	pill.BackgroundTransparency = 0.25
	Kit.corner(pill, UDim.new(0.5, 0))
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Color = Kit.WHITE
	rim.Thickness = 2
	rim.Parent = pill
	local words = Instance.new("TextLabel")
	words.Name = "Words"
	words.BackgroundTransparency = 1
	words.AnchorPoint = Vector2.new(0.5, 0.5)
	words.Position = UDim2.fromScale(0.5, 0.5)
	words.Size = UDim2.fromScale(0.86, 0.72)
	words.Font = Kit.FONT
	words.Text = text
	words.TextScaled = true
	words.TextColor3 = Kit.WHITE
	local ink = Instance.new("UIStroke")
	ink.Color = Kit.INK
	ink.Thickness = 2
	ink.Parent = words
	words.Parent = pill
	pill.Parent = gui
	gui.Parent = holder
end

return StationTitle
