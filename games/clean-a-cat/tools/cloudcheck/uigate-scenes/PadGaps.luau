--!nocheck
-- PadGaps (issue 3707, switch padGaps; live bug hunt in Studio's Controller Emulator). On a gamepad:
--   PadGapsRecapBack: the wash recap card's X wears B's picture, as every window's X does, and B is bound to close it.
-- Fails (an error, which the gate counts) when its point does not hold.
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

return {
	scenes = {
		{
			"PadGapsRecapBack",
			function()
				h.flag("gamepadNav", true)
				h.flag("padGaps", true)
				gamepad(true)
				h.recap(true)
				h.UIShim.advance(3)
				local playerGui = game:GetService("Players").LocalPlayer.PlayerGui
				local key = nil
				for _, item in playerGui:GetDescendants() do
					local parent = item.Parent
					if
						item.Name == "PadBack"
						and parent
						and parent.Name == "Close"
						and parent:FindFirstAncestor("Recap")
					then
						key = item
					end
				end
				if key == nil or not key.Visible then
					error("PadGapsRecapBack: the recap's X shows no B picture on a gamepad")
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		game:GetService("GuiService").SelectedObject = nil
	end,
}
