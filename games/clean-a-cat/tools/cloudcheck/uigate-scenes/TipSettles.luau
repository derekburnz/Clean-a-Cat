--!nocheck
-- TipSettles (issue 4335): a tip too wide for the screen draws smaller, and at the largest text size its words step a
-- whole pixel as it does. The pill then grew and shrank for ever, one HUD redraw a frame, also after it was hidden
-- (main's nightly check, 2026-12-24: the friend chip's colour flickered in a later scene). Without the switch oneTracker.
local h = ...

return {
	scenes = {
		{
			"TipSettles",
			function()
				h.allButtons(true)
				h.flag("tutorialTip", true)
				h.UI.setTip({ step = 2, total = 3, say = "Carry him to the tub" })
				h.UIShim.advance(1)
				local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
				local scale = gui.HUD.Root.TipLine.HudScale
				local settled, changes = scale.Scale, 0
				local watch = scale:GetPropertyChangedSignal("Scale"):Connect(function()
					changes += 1
				end)
				h.UIShim.advance(1)
				watch:Disconnect()
				assert(changes == 0, `the tip pill changed size {changes} times in a second`)
				assert(settled > 0.5, `the tip pill shrank to {settled}`)
			end,
		},
	},
	close = function()
		h.UI.setTip(nil)
	end,
}
