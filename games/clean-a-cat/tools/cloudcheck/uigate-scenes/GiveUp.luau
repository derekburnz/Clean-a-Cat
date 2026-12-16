--!nocheck
-- GiveUp (issue 3363, switch giveUp): the small Give up button at the bottom left of the wash, over the full HUD, first
-- as "Give up", then after one tap as the gold "Sure?". The scene fails (a script error) when the button is missing.
local h = ...

local function button()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("GiveUp", true)
end

return {
	scenes = {
		{
			"GiveUp",
			function()
				h.hud(true)
				h.flag("giveUp", true)
				h.UI.setGiveUp(true)
				h.UIShim.advance(1)
				local b = button()
				if b == nil or not b.Visible then
					error("giveUp: the Give up button does not show", 0)
				end
			end,
		},
		{
			"GiveUpSure",
			function()
				h.hud(true)
				h.flag("giveUp", true)
				h.UI.setGiveUp(true)
				h.UIShim.advance(1)
				local b = button()
				if b == nil or not b.Visible then
					error("giveUp: the Give up button does not show", 0)
				end
				local label = b:FindFirstChild("Label")
				-- one tap asks; the confirming tap would send the remote, so only the first is pressed here
				h.UIShim.fire(h.UIShim.eventOf(b, "Activated"))
				h.UIShim.advance(1)
				if label == nil or label.Text ~= "Sure?" then
					error("giveUp: a first tap does not ask Sure?", 0)
				end
			end,
		},
	},
	close = function()
		h.UI.setGiveUp(false)
	end,
}
