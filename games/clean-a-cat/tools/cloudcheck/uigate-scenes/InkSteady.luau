--!nocheck
-- InkSteady (issue 4783, switch inkSteady): the word on the recap's green Claim! button keeps one outline colour while
-- the card opens. The card opens 2.2 s after the scene, so the gate's settled second covers its pop, and the gate's own
-- jitter check fails the scene when two modules write the outline in turn (a06bigdev, Largest text: 20 changes a second).
local h = ...

return {
	scenes = {
		{
			"InkSteadyClaim",
			function()
				for _, name in
					{
						"recapCard",
						"recapCalm",
						"recapNextFit",
						"recapControls",
						"recapClaim",
						"warmTheme",
						"textInk",
						"inkReach",
						"inkSteady",
					}
				do
					h.flag(name, true)
				end
				h.hud(true)
				h.UI.setToolRow(nil)
				h.UI.setCoins(999999)
				task.delay(2.2, function()
					h.UI.showRecap({
						cat = "Cotton",
						rarity = "Common",
						coins = 8,
						tip = 2,
						bonus = 0,
						stars = 2,
						isNew = false,
						full = true,
						arrived = 1,
					})
				end)
			end,
		},
	},
}
