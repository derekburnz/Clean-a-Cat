--!strict
-- RoundFill: sets a rounded bar's fill so it never pokes out past the bar's round end (switch barRound; rules and
-- Derek's words in shared/BarRoundRules). The fill's parent is the bar; the width follows the bar's own shape, read
-- from its AbsoluteSize, and is set again whenever the bar is resized.
--   RoundFill.set(fill, share)   share 0 to 1 done; with the switch off the old UDim2.fromScale(share, 1)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BarRoundRules = require(Shared:WaitForChild("BarRoundRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local RoundFill = {}

local SHARE = "RoundFillShare" -- attribute on the fill: the last share set
local watched: { [GuiObject]: boolean } = setmetatable({} :: any, { __mode = "k" })

local function apply(fill: GuiObject)
	local share = fill:GetAttribute(SHARE)
	local s = if type(share) == "number" then share else 0
	local bar = fill.Parent
	local ratio = 0
	if bar and bar:IsA("GuiObject") then
		local size = (bar :: GuiObject).AbsoluteSize
		ratio = if size.X > 0 then size.Y / size.X else 0
	end
	local width, shown = BarRoundRules.width(s, ratio, LiveFlags.isOn(BarRoundRules.FLAG))
	fill.Size = UDim2.fromScale(width, 1)
	fill.Visible = shown
end

function RoundFill.set(fill: GuiObject, share: number)
	fill:SetAttribute(SHARE, share)
	if not watched[fill] and LiveFlags.isOn(BarRoundRules.FLAG) then
		local bar = fill.Parent
		if bar and bar:IsA("GuiObject") then
			watched[fill] = true
			-- the bar's size is often 0 at build time and set by its layout a frame later
			local link = (bar :: GuiObject)
				:GetPropertyChangedSignal("AbsoluteSize")
				:Connect(function()
					apply(fill)
				end)
			fill.Destroying:Connect(function()
				link:Disconnect()
			end)
		end
	end
	apply(fill)
end

return table.freeze(RoundFill)
