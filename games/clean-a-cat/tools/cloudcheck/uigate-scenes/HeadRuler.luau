--!nocheck
-- HeadRuler (issue 4574, switch headRuler): the goal card's heading picks its form by measuring the widest words it can
-- hold ("Main Quest 88 / 26"). Seen in Studio after an early Skip: the card showed them for 0.4 seconds. The scene draws
-- goal after goal and fails when the heading, or the coin chip beside it, is ever given words that are not its goal's own.
local h = ...

local Players = game:GetService("Players")

local function shown(name)
	local tracker =
		Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"):FindFirstChild("QuestTracker", true)
	for _, found in tracker:GetDescendants() do
		if
			found.Name == name
			and found.Visible
			and found.Parent.Visible
			and found.AbsoluteSize.X > 0
		then
			return found
		end
	end
	error("headRuler: no " .. name .. " on the goal card")
end

return {
	scenes = {
		{
			"HeadRuler",
			function()
				h.allButtons(true)
				for _, name in
					{
						"hudQuick",
						"hudPolish",
						"goalCardPanel",
						"questTracker",
						"guideQuest",
						"guideGo",
						"guideClaim",
						"goalPics",
						"gettingStarted",
						"goalTapAll",
						"goalPath",
						"goalCardFill",
						"mainQuest",
						"headRuler",
					}
				do
					h.flag(name, true)
				end
				h.hud(true)
				h.UI.setCoins(0)
				local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
				local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
				local function draw(index)
					local line = GuideViewRules.line(GuideRules.PATH_BASE + index, 0, false, nil)
					if line then
						h.UI.setGuide(line)
						h.UIShim.advance(0.1)
					end
					return line
				end
				draw(1)
				local head = shown("Header")
				local reward = shown("Reward"):FindFirstChild("Text")
				local heads, rewards = {}, {}
				head:GetPropertyChangedSignal("Text"):Connect(function()
					table.insert(heads, head.Text)
				end)
				reward:GetPropertyChangedSignal("Text"):Connect(function()
					table.insert(rewards, reward.Text)
				end)
				for _, index in { 2, 3, 1 } do
					table.clear(heads)
					table.clear(rewards)
					local line = draw(index)
					for _, says in heads do
						local place = string.match(says, "(%d+) ?/")
						if place and tonumber(place) ~= line.place then
							error(
								string.format(
									"headRuler: goal %d's heading said %q",
									line.place,
									says
								)
							)
						end
					end
					for _, says in rewards do
						if says ~= line.reward then
							error(
								string.format(
									"headRuler: goal %d's reward said %q",
									line.place,
									says
								)
							)
						end
					end
					if #heads == 0 then
						error("headRuler: the heading never changed, so nothing was checked")
					end
				end
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
