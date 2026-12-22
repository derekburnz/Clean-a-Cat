--!nocheck
-- GiftTick (giftTick, issue 3896): the town gift pop-up the moment its tick is in, held still: the prize up, the tick
-- shown and the stars, name and rarity pill still to come. Fails if the tick is not showing.
-- GiftTickSkip plays a real roll and taps it once: the prize, every piece and the tick must be in, and still open.
local h = ...

local function pose(id, left)
	h.flag("christmasEvent", true)
	h.flag("townGifts", true)
	h.flag("giftReveal", true)
	h.flag("giftTick", true)
	local TownGiftRules = h.UIShim.require("ReplicatedStorage.Shared.TownGiftRules")
	local TownGiftRoll =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
	TownGiftRoll.pose(TownGiftRules.byId(id), left, "tick")
	local gui = game:GetService("Players").LocalPlayer.PlayerGui
	local ok = gui.CleanACat_TownGiftRoll.Card.Ok
	assert(ok.Visible, "giftTick: the tick is not in with the prize")
end

return {
	scenes = {
		{
			"GiftTickCommon",
			function()
				pose("coinsSmall", 11)
			end,
		},
		{
			"GiftTickLegendary",
			function()
				pose("blaze", 0)
			end,
		},
		{
			"GiftTickSkip",
			function()
				pose("blaze", 0) -- the switches
				local TownGiftRules = h.UIShim.require("ReplicatedStorage.Shared.TownGiftRules")
				local TownGiftRoll =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll")
				TownGiftRoll.clear()
				TownGiftRoll.play(TownGiftRules.byId("crate"), 5)
				local gui = game:GetService("Players").LocalPlayer.PlayerGui.CleanACat_TownGiftRoll
				local card = gui.Card
				assert(not card.Reveal.Visible, "giftTick: the roll did not play")
				h.UIShim.fire(h.UIShim.eventOf(gui.Dim, "Activated"))
				assert(card.Reveal.Visible, "giftTick: a tap did not skip the roll")
				assert(not card.Window.Visible, "giftTick: the strip still shows after a skip")
				assert(card.Ok.Visible, "giftTick: the tick is not in after a skip")
				assert(gui.Parent ~= nil, "giftTick: the skip closed it")
			end,
		},
	},
	close = function()
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.TownGiftRoll").clear()
	end,
}
