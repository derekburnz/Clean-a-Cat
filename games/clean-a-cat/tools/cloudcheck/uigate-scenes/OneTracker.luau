--!nocheck
-- OneTracker (issue 2485, switch oneTracker): the Studio look check on dev at 667 x 375 showed two goal trackers at
-- once, the opening's "1/3 Open the box" pill at the top and "Goal 2/26 Hire Jo" under the coins. With the switch on
-- the goal card waits while the tip line shows a step, so this scene shows the pill alone.
local h = ...

return {
	scenes = {
		{
			"OneTracker",
			function()
				h.allButtons(true)
				for _, name in
					{
						"hudQuick",
						"hudPolish",
						"tutorialTip",
						"boxTip",
						"questTracker",
						"guideQuest",
						"guideGo",
						"goalPics",
						"gettingStarted",
						"oneTracker",
					}
				do
					h.flag(name, true)
				end
				local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
				local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
				h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 2, 0, false, 3))
				h.UI.setTip({ step = 1, total = 3, say = "Open the box" })
			end,
		},
	},
	close = function()
		h.UI.setTip(nil)
		h.UI.setGuide(nil)
	end,
}
