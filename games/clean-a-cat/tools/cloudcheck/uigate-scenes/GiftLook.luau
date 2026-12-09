--!nocheck
-- GiftLook (issue 2317, switch giftLook): the Play gifts window in the Cat Cafe gift card look, with windowFit on as
-- dev has it. Two gifts waiting (Claim in the band, a glow on each), one counting down (two taken, the clock in the
-- band) and all five taken.
local h = ...

local function open(seconds, got)
	h.allButtons(true)
	h.flag("windowFit", true)
	h.flag("giftLook", true)
	local ladder = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.PlayGiftLadder")
	ladder.setShown(true)
	ladder.set(seconds, got)
	h.UI.open("PlayGifts")
end

return {
	scenes = {
		{
			"GiftLookReady",
			function()
				open(400, 0)
			end,
		},
		{
			"GiftLookWait",
			function()
				open(400, 2)
			end,
		},
		{
			"GiftLookDone",
			function()
				open(2000, 5)
			end,
		},
	},
}
