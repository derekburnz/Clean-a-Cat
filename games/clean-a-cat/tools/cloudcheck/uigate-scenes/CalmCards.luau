--!nocheck
-- CalmCards (issue 3164): Suds's guide cards that waited for calm (switch calmCards) as the small card at the top
-- right, under the coin pill: "Build an upgrade" with its "Show me" that opens the Build window, "A special visitor!"
-- as an OK quick tip, and the same card without the quick tip look.
local h = ...

local UIShim = h.UIShim
local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function calmCard(id: string, opensWindow: boolean, quick: boolean)
	h.allButtons(true)
	h.UI.setCoins(999999)
	h.flag("sudsBubble", true)
	h.flag("contextAsks", true)
	h.flag("sudsQuickTip", quick)
	h.flag("calmCards", true)
	local picked = BubbleRules.pick({ [id] = true }, {}, isOn)
	assert(picked, "no card for " .. id)
	h.UI.showBubble(BubbleRules.asQuick(picked, opensWindow, isOn))
end

return {
	scenes = {
		{
			"CalmCardBuild",
			function()
				calmCard("build", true, true)
			end,
		},
		{
			"CalmCardSpecial",
			function()
				calmCard("special", false, true)
			end,
		},
		{
			"CalmCardPlain",
			function()
				calmCard("crate", false, false)
			end,
		},
	},
	close = function()
		h.UI.hideBubble()
	end,
}
