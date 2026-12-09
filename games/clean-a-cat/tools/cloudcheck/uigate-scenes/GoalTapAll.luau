--!nocheck
-- GoalTapAll (issue 2495, switch goalTapAll): the Getting Started card keeps its small Go button under the goal's
-- words (before, it hid there), and the whole card is one tap on a goal past the list too. Same HUD as HudPolish.
local h = ...

local function card(place)
	h.allButtons(true)
	h.flag("hudQuick", true)
	h.flag("hudPolish", true)
	h.flag("questTracker", true)
	h.flag("guideQuest", true)
	h.flag("guideGo", true)
	h.flag("goSmall", true)
	h.flag("goalPics", true)
	h.flag("checkinCard", true)
	h.flag("gettingStarted", true)
	h.flag("goalTapAll", true)
	local me = game:GetService("Players").LocalPlayer
	me:SetAttribute("CheckinReady", 3)
	me:SetAttribute("CheckinDays", 2)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(place(GuideRules), 0, false, nil))
end

return {
	scenes = {
		{
			"GoalTapAllStarted",
			function()
				card(function(GuideRules)
					return GuideRules.PATH_BASE + 5
				end)
			end,
		},
		{
			"GoalTapAllPast",
			function()
				card(function(GuideRules)
					return GuideRules.PATH_BASE + #GuideRules.PATH + 1
				end)
			end,
		},
	},
	close = function()
		h.flag("goalTapAll", false)
		h.UI.setGuide(nil)
		local me = game:GetService("Players").LocalPlayer
		me:SetAttribute("CheckinReady", nil)
		me:SetAttribute("CheckinDays", nil)
	end,
}
