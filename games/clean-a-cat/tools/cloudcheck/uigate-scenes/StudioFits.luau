--!nocheck
-- StudioFits (issues 3002, 3003, 3006; Studio device QA on 2026-12-12). Each scene fails (a script error, which the
-- gate counts) when its fix does not hold:
--   RecapNextFit (switch recapNextFit): a customer's recap with Next cat beside the total keeps Next cat inside the card.
--   HelpersShortCoins (switch helperShort): Hire and Level up with 0 coins, drawn grey (a look check, no error of its own).
--   GamepadSafeBuy (switch gamepadSafeBuy): with a gamepad, no window selects a Robux buy first (the Starter pack's
--     "99 Robux · Get pack" was the first pick).
local h = ...

local function gamepad(on)
	local input = game:GetService("UserInputService")
	input.PreferredInput = if on
		then Enum.PreferredInput.Gamepad
		elseif input.TouchEnabled then Enum.PreferredInput.Touch
		else Enum.PreferredInput.KeyboardAndMouse
	h.UIShim.setLastInput(if on then Enum.UserInputType.Gamepad1 else nil)
end

local function find(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") and piece.Visible then
			return piece
		end
	end
	return nil
end

return {
	scenes = {
		{
			"RecapNextFit",
			function()
				h.flag("recapNextFit", true)
				h.recap(true)
				h.UIShim.advance(1)
				local nextCat = find("NextCat")
				local card = nextCat and nextCat:FindFirstAncestor("Card")
				if nextCat and card then
					local right = nextCat.AbsolutePosition.X + nextCat.AbsoluteSize.X
					local edge = card.AbsolutePosition.X + card.AbsoluteSize.X
					if right > edge + 0.5 then
						error(
							string.format(
								"recapNextFit: Next cat ends at x %.1f past the card's %.1f",
								right,
								edge
							)
						)
					end
				end
			end,
		},
		{
			"HelpersShortCoins",
			function()
				h.hud(true)
				h.flag("helpersWindow", true)
				h.flag("workers", true)
				h.flag("menuOnly", true)
				h.flag("helperShort", true)
				h.UI.setCoins(0)
				local HelperViewRules = h.UIShim.require("ReplicatedStorage.Shared.HelperViewRules")
				local values = { WorkerLevel_Jo = 2, WorkerMode_Jo = "wash" }
				local isOn = function(name)
					return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
						== true
				end
				local rows = HelperViewRules.rows(function(name)
					return values[name]
				end, {}, isOn)
				h.UI.setHelpers(HelperViewRules.markShort(rows, 0), false, false)
				h.UI.open("Helpers")
			end,
		},
		{
			"GamepadSafeBuy",
			function()
				h.allButtons(true)
				h.flag("gamepadNav", true)
				h.flag("gamepadSafeBuy", true)
				gamepad(true)
				local GuiService = game:GetService("GuiService")
				local nav =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GamepadNav")
				local paid = {}
				for _, name in h.UI.windowNames() do
					-- Crate is left out as in GamepadNav.luau's scene (Window's fit at the small phone size)
					local opened = name ~= "Crate" and pcall(h.UI.open, name)
					h.UIShim.advance(0.3)
					local frame = nav.openWindow()
					local selected = GuiService.SelectedObject
					if
						opened
						and frame
						and selected
						and selected:IsA("GuiButton")
						and nav.paid(selected)
					then
						local others = 0
						for _, item in frame:GetDescendants() do
							if item:IsA("GuiButton") and item ~= selected and item.Visible then
								others += 1
							end
						end
						if others > 0 then
							table.insert(paid, name)
						end
					end
					h.UI.closeAll()
					h.UIShim.advance(0.1)
				end
				h.UIShim.advance(2)
				if #paid > 0 then
					error(
						`gamepadSafeBuy: a Robux buy selected first in {table.concat(paid, ", ")}`
					)
				end
			end,
		},
		{
			-- (issue 4422) "Get Roblox Plus" costs real money but names no Robux, so GamepadSafeBuy above never saw it
			"GamepadSafePlus",
			function()
				h.flag("gamepadNav", true)
				h.flag("gamepadSafeBuy", true)
				gamepad(true)
				h.UI.open("Plus")
				h.UIShim.advance(0.5)
				local selected = game:GetService("GuiService").SelectedObject
				if selected == nil or selected.Name == "Get" then
					error(
						"gamepadSafeBuy: Roblox Plus opens with its buy button ringed (or nothing)",
						0
					)
				end
			end,
		},
	},
	close = function()
		gamepad(false)
		game:GetService("GuiService").SelectedObject = nil
	end,
}
