--!nocheck
-- DryHold (switch dryHold, issue 3327): the player's own blow dry. The wash meter shows the Dry bar while the step
-- bar is still on the bow's stage (the bows show after the dry), and the step line says the dry's words: one word
-- with kidWords ("Dry!"), the long line without. The gate's layout checks run on both at every gated size.
local h = ...

local function line(kid)
	h.hud(true)
	h.flag("dryHold", true)
	h.flag("kidWords", kid)
	h.UI.setCoins(999999)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashStage("fluffed")
	h.UI.setWashMeter(0.4, "dry")
end

return {
	scenes = {
		{
			"DryHoldBarKid",
			function()
				line(true)
			end,
		},
		{
			"DryHoldBarWords",
			function()
				line(false)
			end,
		},
	},
}
