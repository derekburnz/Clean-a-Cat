--!nocheck
-- SpaClearCard (issue 4110, switch spaClearCard; the Studio check after the live push of 2026-12-23: on a phone in town
-- the Teleport Spa button sat on Suds's "A new helper, hooray!" card, over its words and part of its Sure! button):
-- far from the spa with the Teleport Spa pill up, the new helper card shows. The first scene fails when the pill still
-- shows on the card or within 8 px of it; the second closes the card and fails when the pill does not come back.
-- Without the change both pieces draw at the bottom middle and the first scene fails at every size. The goal card is
-- up as in the report: under dev's switches (calmCards, likeOneX) it is what sends the like card from the top right
-- back down to the bottom on a phone. The third scene has no goal card, so under dev's switches the card stands at the
-- top right: there the pill must stay.
local h = ...

local function town(goal)
	for _, name in { "townRing", "townMap", "homeFar", "teleportSpa", "sudsBubble", "spaClearCard" } do
		h.flag(name, true)
	end
	-- (homeGone, issue 4763) gone in dev's switch state; these scenes are the button as it was
	game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_homeGone", false)
	h.allButtons(true)
	local player = game:GetService("Players").LocalPlayer
	player:SetAttribute("TutorialDone", true)
	if goal then
		local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
		local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
		h.UI.setCoins(1240)
		h.UI.setWashStage(nil)
		h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + 5, 0, false, 3))
	end
	h.UI.setTownHome(true)
	h.UIShim.advance(0.3)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local pill = gui:FindFirstChild("HomeBar"):FindFirstChild("HomeSpa")
	assert(pill.Visible, "SpaClearCard: the button does not show far from the spa")
	return pill, gui:FindFirstChild("SudsBubble", true)
end

local GAP = 8

local function near(a, b)
	local a0, a1 = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
	local b0, b1 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	return a0.X < b1.X + GAP and a1.X > b0.X - GAP and a0.Y < b1.Y + GAP and a1.Y > b0.Y - GAP
end

return {
	scenes = {
		{
			"SpaClearCard",
			function()
				local pill, card = town(true)
				h.UI.showLikeAsk("helper", function() end)
				h.UIShim.advance(1)
				assert(card and card.Visible, "SpaClearCard: the new helper card does not show")
				assert(
					not (pill.Visible and near(pill, card)),
					"SpaClearCard: the Teleport Spa button shows on the new helper card"
				)
			end,
		},
		{
			"SpaClearCardGone",
			function()
				local pill, card = town(true)
				h.UI.showLikeAsk("helper", function() end)
				h.UIShim.advance(1)
				h.UI.hideBubble()
				h.UIShim.advance(0.3)
				assert(not card.Visible, "SpaClearCardGone: the card did not close")
				assert(
					pill.Visible,
					"SpaClearCardGone: the button did not come back when the card closed"
				)
			end,
		},
		{
			"SpaClearCardSide",
			function()
				local pill, card = town(false)
				h.UI.showLikeAsk("helper", function() end)
				h.UIShim.advance(1)
				assert(card and card.Visible, "SpaClearCardSide: the new helper card does not show")
				assert(
					pill.Visible ~= near(pill, card),
					"SpaClearCardSide: the button is "
						.. (if pill.Visible then "on the card" else "gone with no card near it")
				)
			end,
		},
	},
	close = function()
		h.UI.hideBubble()
		h.UI.setGuide(nil)
		h.UI.closeAll()
		h.UI.setTownHome(false)
	end,
}
