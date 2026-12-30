--!nocheck
-- QuestRarity (issue 5172, switch questRarity). Derek 2026-12-29: "sort quests by legendary rarity ones / higher rarity
-- quests at top". His own picture's quests, which the server sent blue first. Fails when the Daily cards do not stand
-- crate, gold, blue, then pale from the top.
-- QuestCrateClear (issue 5197, switch dailyCrateClear). Derek 2026-12-29: "instead of showing daily crate done just clear
-- the area when done". Fails when the crate is not there at 2 of 3 quests, or when finishing the third with the window
-- open leaves its card, or a gap where it was.
local h = ...

local function open(done)
	for _, flag in
		{
			"quests",
			"questTabs",
			"dailyFive",
			"questPictures",
			"questCards",
			"cosmeticCrates",
			"questRarity",
			"dailyCrateClear",
		}
	do
		h.flag(flag, true)
	end
	local QuestRules = h.UIShim.require("ReplicatedStorage.Shared.QuestRules")
	local entries = {}
	for index, id in { "wash10", "special1", "early2", "bow3", "wStars20", "wSpecial2" } do
		local q = QuestRules.get(id)
		table.insert(entries, {
			id = id,
			text = q.text,
			goal = q.goal,
			progress = if index <= done then q.goal else 0,
			coins = q.coins,
			weekly = q.coins >= 200,
			done = index <= done,
		})
	end
	h.UI.setQuests(entries, false, true, nil)
end

local function want(where, words)
	local list = nil
	for _, d in game:GetService("Players").LocalPlayer.PlayerGui:GetDescendants() do
		if d.Name == "Cards" and d:FindFirstChild("Quest1") then
			list = d
		end
	end
	if list == nil then
		error(`{where}: no Daily list`)
	end
	local cards = {}
	for _, card in list:GetChildren() do
		if card:IsA("Frame") then
			table.insert(cards, card)
		end
	end
	table.sort(cards, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)
	if #cards ~= #words then
		error(`{where}: {#cards} cards, not {#words}`)
	end
	for index, text in words do
		local got = cards[index].Middle.Say.Text
		if got ~= text then
			error(`{where}: card {index} is "{got}", not "{text}"`)
		end
	end
	local gap = cards[1].AbsolutePosition.Y - list.AbsolutePosition.Y
	if gap > 8 then
		error(`{where}: {math.floor(gap)} px of nothing over the first card`)
	end
end

local QUESTS =
	{ "Wash 1 special cat", "Wash 10 customer cats", "Take 2 cats early", "Put a bow on 3 cats" }
local WITH_CRATE = { "Daily crate", table.unpack(QUESTS) }

return {
	scenes = {
		{
			"QuestRarity",
			function()
				open(0)
				h.UI.open("Quests")
				h.UI.questTab("today")
				h.UIShim.advance(1)
				want("QuestRarity", WITH_CRATE)
			end,
		},
		{
			"QuestCrateClear",
			function()
				open(2)
				h.UI.open("Quests")
				h.UI.questTab("today")
				h.UIShim.advance(1)
				want("QuestCrateClear at 2 of 3", WITH_CRATE)
				open(3)
				h.UIShim.advance(1)
				want("QuestCrateClear at 3 of 3", QUESTS)
			end,
		},
	},
	close = function()
		h.UI.close("Quests")
	end,
}
