--!nocheck
-- NotifyAskEvent (switch eventAsk): Suds's notification ask for the next event, due from 1:00 of a session. The cloud
-- gate cannot load the bell picture, so it shows blank there; the scene checks the words and the button's room.
local h = ...

return {
	scenes = {
		{
			"NotifyAskEventBubble",
			function()
				h.hud(true)
				h.flag("sudsBubble", true)
				h.flag("bubbleTitle", true)
				h.flag("eventAsk", true)
				h.UI.setCoins(1240)
				h.UI.setWashStage(nil)
				local NotifyAskRules = h.UIShim.require("ReplicatedStorage.Shared.NotifyAskRules")
				h.UI.showBubble(NotifyAskRules.BUBBLE_EVENT)
			end,
		},
	},
}
