--!nocheck
-- NotifyAskDaily (switch comeBackReal, issue 5299): Suds's notification ask where the daily message can be sent too. The
-- cloud gate cannot load the bell picture, so it shows blank there; the scene checks the words and the button's room.
local h = ...

return {
	scenes = {
		{
			"NotifyAskDailyBubble",
			function()
				h.hud(true)
				h.flag("sudsBubble", true)
				h.flag("bubbleTitle", true)
				h.flag("eventAsk", true)
				h.flag("comeBackNotify", true)
				h.flag("comeBackReal", true)
				h.UI.setCoins(1240)
				h.UI.setWashStage(nil)
				local NotifyAskRules = h.UIShim.require("ReplicatedStorage.Shared.NotifyAskRules")
				h.UI.showBubble(NotifyAskRules.BUBBLE_DAILY)
			end,
		},
	},
}
