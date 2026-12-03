--!strict
-- Switch bonusPics (issue 1587): a small picture in front of a bonus line's words, so a child who cannot read yet
-- can still tell which bonus it is. BonusPicRules picks the picture from the words; this draws it.
--
--   BonusPic.on()                          whether the switch is on
--   BonusPic.room(text, size)              design px the picture takes in front of `text` (0 when off or none)
--   BonusPic.decorate(label, text, size)   puts the picture in front of the label's words and makes the words start
--                                          after it; returns the design px it took (0 when off or none)
--
-- The label's words go left-aligned after the picture, so a caller that centres the line sizes the label to
-- BonusPic.room plus the words' width and lets its list centre it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BonusPicRules = require(Shared:WaitForChild("BonusPicRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local Icons = require(script.Parent:WaitForChild("HUD"):WaitForChild("Icons"))

local BonusPic = {}

local GAP = 4 -- design px between the picture and the words
local GROW = 4 -- design px: the picture is a little taller than the words' size, so it reads at a glance

function BonusPic.on(): boolean
	return LiveFlags.isOn(BonusPicRules.FLAG)
end

function BonusPic.room(text: string, size: number): number
	if not BonusPic.on() or BonusPicRules.of(text) == nil then
		return 0
	end
	return size + GROW + GAP
end

function BonusPic.decorate(label: TextLabel, text: string, size: number): number
	local old = label:FindFirstChild("BonusPic")
	if old then
		old:Destroy()
	end
	local icon = if BonusPic.on() then BonusPicRules.of(text) else nil
	if icon == nil then
		return 0
	end
	local side = size + GROW
	local found = label:FindFirstChildOfClass("UIPadding")
	local pad: UIPadding = if found then found :: UIPadding else Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, side + GAP)
	pad.Parent = label
	label.TextXAlignment = Enum.TextXAlignment.Left
	-- the label's padding moves its children too, so the picture sits back out in the padding
	local holder = Instance.new("Frame")
	holder.Name = "BonusPic"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.Position = UDim2.new(0, -(side + GAP), 0.5, 0)
	holder.Size = UDim2.fromOffset(side, side)
	holder.ZIndex = label.ZIndex
	holder.Parent = label
	Icons.draw(icon, holder)
	return side + GAP
end

return table.freeze(BonusPic)
