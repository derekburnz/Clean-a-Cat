--!nocheck
-- PlayGiftSteps (issue 2550, switch playGiftSteps; issue 2549, switch claimAll): the Play gifts window in the gift card
-- look with the ten gift hour ladder, each gift's words under its picture, as dev has it. Three gifts waiting (Claim
-- all with its count in the band) and seven taken with the 40 minute gift counting down.
local h = ...

local function open(seconds, got)
	h.allButtons(true)
	h.flag("windowFit", true)
	h.flag("giftLook", true)
	h.flag("playGiftSteps", true)
	h.flag("claimAll", true)
	local ladder = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
	ladder.setShown(true)
	ladder.set(seconds, got)
	h.UI.open("PlayGifts")
end

return {
	scenes = {
		{
			"PlayGiftStepsAll",
			function()
				open(650, 0)
			end,
		},
		{
			"PlayGiftStepsWait",
			function()
				open(2000, 7)
			end,
		},
	},
	-- the two switches this file turns on go back off, so later scenes see the five gift ladder and no Claim all
	close = function()
		h.flag("playGiftSteps", false)
		h.flag("claimAll", false)
	end,
}
