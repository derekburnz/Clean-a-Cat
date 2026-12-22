--!strict
-- RoundFill: sets a rounded bar's fill so it never pokes out past the bar's round end (switch barRound; rules and
-- Derek's words in shared/BarRoundRules). The fill's parent is the bar; the width follows the bar's own shape, read
-- from its AbsoluteSize, and is set again right after the bar is resized, never inside the resize signal itself.
--   RoundFill.set(fill, share)   share 0 to 1 done; with the switch off the old UDim2.fromScale(share, 1)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BarRoundRules = require(Shared:WaitForChild("BarRoundRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local RoundFill = {}

local SHARE = "RoundFillShare" -- attribute on the fill: the last share set
local watched: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local queued: { [GuiObject]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- fills waiting for a refit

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

-- (issue 3881) Reading AbsoluteSize inside a bar's own resize signal can lay the window out again, which moves the
-- card, resizes the bar and fires the signal inside itself ("Maximum event re-entrancy depth exceeded" on the
-- CatPass at PC size). So a resize only asks for one refit, run once the signal is over. The mark comes off after
-- the refit: a resize its own read sets off is already in the size it read, so it never asks for another.
local function refit(fill: GuiObject)
	if queued[fill] then
		return
	end
	queued[fill] = true
	task.defer(function()
		apply(fill)
		queued[fill] = nil
	end)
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
					refit(fill)
				end)
			fill.Destroying:Connect(function()
				link:Disconnect()
			end)
		end
	end
	apply(fill)
end

return table.freeze(RoundFill)
