--!nocheck
-- LeaveSell (issue 3299): the big leave screen over the pause summary's backdrop, with both hooks (the next daily
-- reward and what the helpers earn an hour while away), then with the reward alone and a long gift name. At phone
-- sizes the hooks are the banner in the top bar strip, right of Roblox's own buttons; the scene fails when a hook has
-- no banner half and no card to show it. `close` hides it and hands the cards back to the pause summary.
local h = ...

local function on(flag)
	return flag == "helperAway" or flag == "workers"
end

local function show(input)
	h.flag("pauseSummary", true)
	h.flag("leaveSell", true)
	local Rules = h.UIShim.require("ReplicatedStorage.Shared.LeaveSellRules")
	local hooks = Rules.hooks(input, on)
	h.UI.setPauseSummary("+1,284", {})
	h.UI.setLeaveSell(hooks)
	h.UI.showPauseSummary(true)
	if #hooks == 0 then
		error("LeaveSell: the scene's input made no hook")
	end
end

return {
	scenes = {
		{
			"LeaveSellBoth",
			function()
				show({
					checkin = true,
					ready = nil,
					days = 1,
					plus = true,
					best = true,
					week = 1,
					windowCats = 4,
					helperLevels = { 3, 2 },
				})
			end,
		},
		{
			"LeaveSellRewardLong",
			function()
				show({
					checkin = true,
					ready = 7,
					days = 6,
					plus = true,
					best = true,
					week = 2.5,
					windowCats = 0,
					helperLevels = {},
				})
			end,
		},
	},
	close = function()
		h.UI.setLeaveSell(nil)
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
	end,
}
