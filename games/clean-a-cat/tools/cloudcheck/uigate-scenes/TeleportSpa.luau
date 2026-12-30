--!nocheck
-- TeleportSpa (issue 4005, switch teleportSpa; Derek 2026-12-22: "sometimes spa button (rename it teleport spa) stays
-- in view when menus are open"): the longer pill, house picture and "Teleport Spa", at the bottom middle over the full
-- HUD, and the same moment with the Shop open, where no pill may show. The second scene opens the window after the
-- pill is up and never asks the controller again, so it fails if the button waits for the controller's next look.
-- The real controllers with windows opening and closing in town: ringcheck.luau.
local h = ...

local function town()
	h.flag("townRing", true)
	h.flag("townMap", true)
	h.flag("homeFar", true)
	h.flag("teleportSpa", true)
	-- (homeGone, issue 4763) gone in dev's switch state; these scenes are the button as it was
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_homeGone", false)
	h.allButtons(true)
	game:GetService("Players").LocalPlayer:SetAttribute("TutorialDone", true)
	h.UI.setTownHome(true)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("HomeBar"):FindFirstChild("HomeSpa")
end

return {
	scenes = {
		{
			"TeleportSpa",
			function()
				local pill = town()
				h.UIShim.advance(0.3)
				assert(pill.Visible, "TeleportSpa: the button does not show far from the spa")
				local words = pill:FindFirstChild("Label")
				assert(words.Text == "Teleport Spa", `TeleportSpa: the button reads {words.Text}`)
				local screen = pill.Parent.AbsoluteSize
				local at, size = pill.AbsolutePosition, pill.AbsoluteSize
				assert(
					at.X >= 0 and at.X + size.X <= screen.X and size.Y >= 44,
					`TeleportSpa: the button is {size.X} by {size.Y} at {at.X} on {screen.X}`
				)
				assert(
					words.AbsolutePosition.X + words.AbsoluteSize.X <= at.X + size.X,
					"TeleportSpa: the words run out of the button"
				)
			end,
		},
		{
			"TeleportSpaMenu",
			function()
				local pill = town()
				h.UIShim.advance(0.3)
				assert(
					pill.Visible,
					"TeleportSpaMenu: the button does not show before the menu opens"
				)
				h.UI.open("Shop")
				h.UIShim.advance(0.05)
				assert(h.UI.isOpen("Shop"), "TeleportSpaMenu: the Shop did not open")
				assert(not pill.Visible, "TeleportSpaMenu: the button shows over the open menu")
			end,
		},
	},
	close = function()
		h.UI.closeAll()
		h.UI.setTownHome(false)
	end,
}
