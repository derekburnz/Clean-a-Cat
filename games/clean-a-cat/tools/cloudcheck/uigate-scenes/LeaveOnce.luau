--!nocheck
-- LeaveOnce (issue 3706, switch leaveOnce; live bug hunt 2026-12-20: on Roblox's leave menu the big "Day 1 reward" card
-- and the top banner said the same thing, the banner reading "Ready now!: Royal Crate"). With a reward ready now, the
-- leave screen shows its big cards or its top banner, never both, and the banner names the gift first. Fails (a
-- script error, which the gate counts) when a card and the banner show together.
local h = ...

local function on(flag)
	return flag == "helperAway" or flag == "workers" or flag == "leaveOnce"
end

return {
	scenes = {
		{
			"LeaveOnceReady",
			function()
				h.flag("pauseSummary", true)
				h.flag("leaveSell", true)
				h.flag("leaveOnce", true)
				local Rules = h.UIShim.require("ReplicatedStorage.Shared.LeaveSellRules")
				local hooks = Rules.hooks({
					checkin = true,
					ready = 1,
					days = 0,
					plus = true,
					best = true,
					week = 1,
					windowCats = 4,
					helperLevels = { 3 },
				}, on)
				h.UI.setPauseSummary("+1,284", {})
				h.UI.setLeaveSell(hooks)
				h.UI.showPauseSummary(true)
				local gui = game:GetService("Players").LocalPlayer.PlayerGui
					:FindFirstChild("LeaveSell")
				if not (gui and gui.Enabled) then
					error("leaveOnce: the leave screen did not show")
				end
				local banner = gui:FindFirstChild("Banner")
				local cardShown = false
				for _, name in { "Reward", "Earn" } do
					local c = gui:FindFirstChild(name)
					if c and c.Visible then
						cardShown = true
					end
				end
				if cardShown and banner and banner.Visible then
					error("leaveOnce: a big card and the banner show together")
				end
			end,
		},
	},
	close = function()
		h.UI.setLeaveSell(nil)
		h.UI.showPauseSummary(false)
		h.UI.setPauseSummary(nil, {})
	end,
}
