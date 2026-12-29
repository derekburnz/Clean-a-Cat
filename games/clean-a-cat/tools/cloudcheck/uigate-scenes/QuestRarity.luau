--!nocheck
-- QuestRarity (issue 5172, switch questRarity). Derek 2026-12-29: "sort quests by legendary rarity ones / higher rarity
-- quests at top". His own picture's quests, which the server sent blue first. Fails when the Daily cards do not stand
-- crate, gold, blue, then pale from the top.
local h = ...

local WANT = { "Daily crate", "Wash 1 special cat", "Wash 10 customer cats", "Take 2 cats early", "Put a bow on 3 cats" }

return {
	scenes = {
		{
			"QuestRarity",
			function()
				for _, flag in
					{ "quests", "questTabs", "dailyFive", "questPictures", "questCards", "cosmeticCrates", "questRarity" }
				do
					h.flag(flag, true)
				end
				local QuestRules = h.UIShim.require("ReplicatedStorage.Shared.QuestRules")
				local entries = {}
				for _, id in { "wash10", "special1", "early2", "bow3", "wStars20", "wSpecial2" } do
					local q = QuestRules.get(id)
					table.insert(entries, {
						id = id,
						text = q.text,
						goal = q.goal,
						progress = 0,
						coins = q.coins,
						weekly = q.coins >= 200,
						done = false,
					})
				end
				h.UI.setQuests(entries, false, true, nil)
				h.UI.open("Quests")
				h.UI.questTab("today")
				h.UIShim.advance(1)
				local cards = {}
				for _, d in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
					if d.Name == "Cards" and d:FindFirstChild("DailyCrate") then
						for _, card in d:GetChildren() do
							if card:IsA("Frame") then
								table.insert(cards, card)
							end
						end
					end
				end
				table.sort(cards, function(a, b)
					return a.AbsolutePosition.Y < b.AbsolutePosition.Y
				end)
				for index, want in WANT do
					local card = cards[index]
					local got = if card then card.Middle.Say.Text else "nothing"
					if got ~= want then
						error(`QuestRarity: card {index} is "{got}", not "{want}"`)
					end
				end
			end,
		},
	},
	close = function()
		h.UI.close("Quests")
	end,
}
