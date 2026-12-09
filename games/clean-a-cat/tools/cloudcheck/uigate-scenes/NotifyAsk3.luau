--!nocheck
-- NotifyAsk3 (issue 2299): Suds's notification ask after the tutorial and 3 minutes, with the event and daily words
-- and a bell on its Sure! button. The cloud gate cannot load the bell picture, so it shows blank there; the scene
-- checks the longer title and the button's room. Scenes.close takes the bubble away.
local h = ...

return {
	scenes = {
		{
			"NotifyAsk3Bubble",
			function()
				h.hud(true)
				h.flag("sudsBubble", true)
				h.flag("bubbleTitle", true)
				h.flag("notifyAsk3", true)
				h.UI.setCoins(1240)
				h.UI.setWashStage(nil)
				local NotifyAskRules = h.UIShim.require("ReplicatedStorage.Shared.NotifyAskRules")
				h.UI.showBubble(NotifyAskRules.BUBBLE3)
			end,
		},
	},
}
