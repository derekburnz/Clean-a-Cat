--!nocheck
-- GiftBoard (issue 2710, switch giftBoard): the Play gifts window as a strip over a grid of gift cards, with windowFit
-- on as dev has it. The ten gift ladder with three waiting (Claim on the first, Ready on two, Claim all in the strip),
-- seven taken with the 40 minute gift counting down, all ten taken, and the five gift ladder with one counting down.
local h = ...

local function open(seconds, got, ten)
	h.allButtons(true)
	h.flag("windowFit", true)
	h.flag("giftBoard", true)
	h.flag("giftsTomorrow", true)
	h.flag("playGiftSteps", ten)
	h.flag("claimAll", true)
	local ladder = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
	ladder.setShown(true)
	ladder.set(seconds, got)
	h.UI.open("PlayGifts")
end

return {
	scenes = {
		{
			"GiftBoardAll",
			function()
				open(650, 0, true)
			end,
		},
		{
			"GiftBoardWait",
			function()
				open(2000, 7, true)
			end,
		},
		{
			"GiftBoardDone",
			function()
				open(3700, 10, true)
			end,
		},
		{
			"GiftBoardFive",
			function()
				open(400, 2, false)
			end,
		},
	},
	-- the switches this file turns on go back off, so later scenes see the windows as before
	close = function()
		h.flag("giftBoard", false)
		h.flag("giftsTomorrow", false)
		h.flag("playGiftSteps", false)
		h.flag("claimAll", false)
	end,
}
