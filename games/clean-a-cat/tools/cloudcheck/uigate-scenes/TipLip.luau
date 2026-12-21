--!nocheck
-- TipLip (issue 3742, switch tipLip): Derek's Studio phone test showed the opening's "Open the box" tip pill with a dark
-- block far bigger than the pill behind it. With the switch on the lip is the pill's own ink back; this scene draws
-- the pill as the opening shows it (no step count, goal card waiting) so the gate sees its size at every device.
local h = ...

return {
	scenes = {
		{
			"TipLip",
			function()
				h.allButtons(true)
				for _, name in
					{
						"hudQuick",
						"hudPolish",
						"tutorialTip",
						"boxTip",
						"noStepCount",
						"oneTracker",
						"tipLip",
					}
				do
					h.flag(name, true)
				end
				h.UI.setTip({ step = 1, total = 3, say = "Open the box" })
			end,
		},
	},
	close = function()
		h.UI.setTip(nil)
	end,
}
