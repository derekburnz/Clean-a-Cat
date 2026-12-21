--!nocheck
-- FreePetSolo (issue 3765, switch freePetSolo; Derek 2026-12-21: "when at the free pet section only show them the
-- join group for pet crate that way they don't get distracted and actually join group"): the free pet stand's ring
-- opens the Gift window on its own (WindowTabs.solo, as GiftCardController.open does), with the Rewards window's tabs
-- on as dev has them: one gift crate card with Join and no tab row, then the playtime crate alone after gift 1.
-- Fails (a script error) when the tab row shows on the solo open.
local h = ...

local function open(stage, group, claimed, paid, played, playClaimed)
	h.allButtons(true)
	for _, key in
		{
			"giftStand",
			"pets",
			"freeRewards",
			"groupVerify",
			"giftCrate",
			"joinPromptCheck",
			"giftFlow",
			"cratePics",
			"windowFit",
			"freePetCard",
			"freePetSolo",
			"hudQuick",
			"windowTabRow",
			"rewardsOne",
			"checkinCard",
			"playGifts",
		}
	do
		h.flag(key, true)
	end
	h.UI.setGift({
		lit = true,
		favourite = false,
		group = group,
		claimed = claimed,
		stage = stage,
		free = {
			likeAsked = false,
			likeIn = 0,
			likeClaimed = paid,
			played = played,
			playClaimed = playClaimed,
		},
		verify = "",
		coinsPaid = paid,
	})
	h.UI.closeAll()
	h.UIShim.advance(0.5)
	h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs").solo("Gift")
	h.UI.open("Gift")
	h.UIShim.advance(1)
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	for _, d in gui:GetDescendants() do
		if d.Name == "Tabs" and d:IsA("GuiObject") and d.Visible and d.Parent and d.Parent.Name == "Band" then
			error("FreePetSolo: a tab row shows on the stand's solo open")
		end
	end
end

return {
	scenes = {
		{
			"FreePetSoloJoin",
			function()
				open(1, false, false, false, 600, false)
			end,
		},
		{
			"FreePetSoloPlay",
			function()
				open(2, true, true, true, 1260, false)
			end,
		},
	},
}
