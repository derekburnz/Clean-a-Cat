--!nocheck
-- GiftTop (issue 3528, switch giftTop): the Play gifts window's top strip as the next gift's card, with windowFit on
-- as dev has it. Counting down (gray Claim), one gift waiting (green Claim), three waiting (Claim all with its count)
-- and every gift taken, on the ten gift ladder, and the five gift ladder counting down.
local h = ...

local function open(seconds, got, ten)
	h.allButtons(true)
	h.flag("windowFit", true)
	h.flag("giftBoard", true)
	h.flag("giftsTomorrow", true)
	h.flag("giftTop", true)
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
			"GiftTopWait",
			function()
				open(2000, 7, true)
			end,
		},
		{
			"GiftTopReady",
			function()
				open(310, 1, true)
			end,
		},
		{
			"GiftTopAll",
			function()
				open(650, 0, true)
			end,
		},
		{
			"GiftTopDone",
			function()
				open(3700, 10, true)
			end,
		},
		{
			"GiftTopFive",
			function()
				open(400, 2, false)
			end,
		},
	},
	close = function()
		h.flag("giftBoard", false)
		h.flag("giftsTomorrow", false)
		h.flag("giftTop", false)
		h.flag("playGiftSteps", false)
		h.flag("claimAll", false)
	end,
}
