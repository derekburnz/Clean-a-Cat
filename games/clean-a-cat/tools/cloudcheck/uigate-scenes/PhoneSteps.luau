--!nocheck
-- PhoneSteps (issue 2383, switch phoneSteps): a wash on a phone with the tick list switch on, so the circles show
-- (the card does not fit a short screen): step 2 of 4 with numbered circles, the step line in Roblox's top bar row
-- and the wash bar under it. PhoneStepsLong: the bow step's long words, which do not fit the bar row, so the line
-- stays under it. Before the switch (HudMeter) the circles were blank and the line sat under the bar row.
local h = ...

local function wash(stage, fraction, step)
	h.hud(true)
	h.flag("washChecklist", true)
	h.flag("phoneSteps", true)
	h.UI.setCoins(999999)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashStage(stage)
	h.UI.setWashMeter(fraction, step)
end

return {
	scenes = {
		{
			"PhoneSteps",
			function()
				wash("clean", 0.35, "brush")
			end,
		},
		{
			"PhoneStepsLong",
			function()
				wash("fluffed", nil, nil)
			end,
		},
	},
}
