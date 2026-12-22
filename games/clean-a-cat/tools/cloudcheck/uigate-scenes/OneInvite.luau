--!nocheck
-- OneInvite (switch oneInvite, issue 3872; Derek 2026-12-22: "don't know why their is a 2nd friend symbol beside money
-- we don't need that"): a join as a returning player has it. The HUD is calm until the save says the first cat was
-- washed, the invite and a friend arrive during the calm, then the calm lifts with no coin earned. The friends
-- picture beside the coins must not show at any point, and the top row's button must.
local h = ...

local function pieces()
	local side = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.HUD.SideButtons")
	local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local chip = nil
	for _, d in gui:GetDescendants() do
		if d.Name == "Friends" and d:IsA("Frame") and d:FindFirstChild("Chip") then
			chip = d
		end
	end
	return side.find("Invite"), chip
end

return {
	scenes = {
		{
			"OneInvite",
			function()
				h.allButtons(true)
				for _, name in
					{
						"hudQuick",
						"hudPolish",
						"topIconRow",
						"hudDeclutter",
						"inviteChip",
						"friendBonus",
						"inviteTop",
						"firstCalm",
						"oneInvite",
					}
				do
					h.flag(name, true)
				end
				h.UI.setCoins(29647)
				h.UI.setFirstCalm(true)
				h.UI.setFriends(1)
				h.UI.setInvite(true)
				h.UIShim.advance(0.1)
				local _, early = pieces()
				if early == nil or early.Visible then
					error("OneInvite: the friends picture shows beside the coins during the calm")
				end
				h.UI.setFirstCalm(false)
				h.UIShim.advance(0.1)
				local button, chip = pieces()
				if button == nil or not button.Visible then
					error("OneInvite: no Invite button in the top row")
				end
				if chip.Visible then
					error("OneInvite: the friends picture stays beside the coins after the calm")
				end
			end,
		},
	},
	close = function()
		h.UI.setFirstCalm(false)
		h.UI.setInvite(false)
		h.UI.setFriends(nil)
	end,
}
