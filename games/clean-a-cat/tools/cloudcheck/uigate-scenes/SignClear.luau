--!nocheck
-- SignClear (switch signClear, issue 3894): the town names step off the HUD by the boxes StationTitle.hudBoxes reads.
-- Fails when a box is missing for the coins or the menu buttons, or when an open window or a full screen layer is
-- taken for a HUD piece (every name would hide), and when the mailbox's name is not its window's.
local h = ...

return {
	scenes = {
		{
			"SignClear",
			function()
				h.flag("signClear", true)
				h.allButtons(true)
				h.UI.setCoins(4000)
				h.UI.setWashStage(nil)
				h.UIShim.advance(0.5)
				local ui = "StarterPlayer.StarterPlayerScripts.Client.UI."
				local StationTitle = h.UIShim.require(ui .. "StationTitle")
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.StationTitleViewRules")
				local gui = game:GetService("Players").LocalPlayer
					:FindFirstChildOfClass("PlayerGui")
				local root = gui:FindFirstChild("HUD"):FindFirstChild("Root")
				local boxes = StationTitle.hudBoxes()
				for _, name in { "Coins", "SideButtons" } do
					local piece = root:FindFirstChild(name)
					local at, size = piece.AbsolutePosition, piece.AbsoluteSize
					local x, y = at.X + size.X / 2, at.Y + size.Y / 2
					assert(
						Rules.hides({ l = x - 5, t = y - 5, r = x + 5, b = y + 5 }, boxes, false),
						`SignClear: a name over {name} would stay`
					)
				end
				local all = root.AbsoluteSize
				local x, y = all.X / 2, all.Y * 0.6
				assert(
					not Rules.hides({ l = x - 5, t = y - 5, r = x + 5, b = y + 5 }, boxes, false),
					"SignClear: a name in the open middle of the screen would hide"
				)
				local card = h.UIShim.require(ui .. "FeedbackCard")
				assert(
					Rules.text("Feedback", true) == card.TITLE,
					"SignClear: the mailbox's name is not its window's"
				)
			end,
		},
	},
}
