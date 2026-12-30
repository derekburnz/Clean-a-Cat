--!nocheck
-- AchieveLook (issue 5174, switch achieveLook). Derek 2026-12-29, on the white Awards tab: "make the coloring contrast
-- better ... rename awards menu to achievements and give it a better icon". The Quests window's Achievements tab with the
-- tracks of his picture, two of them ready to claim. Fails when
--   AchieveLook        the tab does not say Achievements or runs over its neighbour, a card is white, misses its bar,
--                      count, stars or prize, its words do not fit, or a ready one has no Claim clear of its prize
--   AchieveLookTitles  a title (worn, owned, locked) is white or cannot be scrolled to
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function shown(inst)
	local node = inst
	while node and not node:IsA("PlayerGui") do
		if
			(node:IsA("GuiObject") and not node.Visible)
			or (node:IsA("LayerCollector") and not node.Enabled)
		then
			return false
		end
		node = node.Parent
	end
	return true
end

local function find(name)
	for _, d in gui():GetDescendants() do
		if d.Name == name and shown(d) then
			return d
		end
	end
	error(`no {name} in view`)
end

local function row(key, icon, text, tier, count, from, target, coins, crateKind)
	return {
		key = key,
		icon = icon,
		text = text,
		tier = tier,
		count = count,
		from = from,
		target = target,
		ready = count >= target,
		coins = coins,
		crate = crateKind ~= nil,
		crateKind = crateKind,
	}
end

local AWARDS = {
	rows = {
		row("wash", "Sponge", "Wash cats", 1, 25, 10, 25, 200),
		row("stars", "Star", "Great washes", 1, 12, 5, 15, 200),
		row("coins", "Coins", "Earn coins", 3, 29197, 20000, 75000, 400),
		row("crates", "Crate", "Open crates", 2, 15, 10, 25, 300, "cosmetic"),
		row("dirty", "Mud", "Very dirty cats", 1, 8, 5, 15, 200),
		row("bows", "Bow", "Tie bows", 4, 500, 200, 500, 500, "normal"),
	},
	titleEntries = {
		{
			key = "a",
			name = "Rookie Washer",
			icon = "Coins",
			owned = true,
			worn = true,
			owns = 1,
			wears = 5,
		},
		{
			key = "b",
			name = "Bow Beginner",
			icon = "Sparkle",
			owned = true,
			worn = false,
			owns = 1,
			wears = 5,
		},
		{
			key = "c",
			name = "Very Muddy Champion",
			icon = "Coins",
			owned = false,
			worn = false,
			owns = 1,
			wears = 5,
		},
	},
}

local function quest(id, weekly)
	return {
		id = id,
		text = id,
		goal = 5,
		progress = 1,
		coins = 50,
		weekly = weekly == true,
		done = false,
	}
end

local function open()
	for _, flag in
		{
			"quests",
			"questTabs",
			"questCards",
			"questPassAwards",
			"passButton",
			"claimAll",
			"claimAllMiddle",
			"questClaimRow",
			"leakQuests",
			"barRound",
			"achieveLook",
		}
	do
		h.flag(flag, true)
	end
	-- a day's and a week's quests: their lists set the window's height on every tab
	h.UI.setQuests(
		h.UIShim.require("ReplicatedStorage.Shared.QuestViewRules").clean({
			quest("wash5"),
			quest("dirty2"),
			quest("stars3x4"),
			quest("wash10"),
			quest("special1"),
			quest("wStars20", true),
			quest("wSpecial2", true),
			quest("wDirt4x10", true),
		}),
		false,
		true
	)
	h.UI.setAwards(AWARDS)
	h.UI.open("Quests")
	h.UI.questTab("awards")
	h.UIShim.advance(1)
end

local function cards(prefix)
	local out = {}
	for _, child in find("Cards"):GetChildren() do
		if child.Name:match(`^{prefix}%d`) then
			if child:FindFirstChild("Face") == nil then
				error(`{child.Name} is a plain white card`)
			end
			for _, d in child:GetDescendants() do
				if
					d:IsA("TextLabel")
					and d.TextBounds.X > d.AbsoluteSize.X + 1
					and d.Name ~= "Label"
				then
					error(`"{d.Text}" does not fit its box in {child.Name}`)
				end
			end
			table.insert(out, child)
		end
	end
	return out
end

return {
	scenes = {
		{
			"AchieveLook",
			function()
				open()
				local pill = find("TabAwards")
				if pill.Label.Text ~= "Achievements" then
					error(`the tab says "{pill.Label.Text}"`)
				end
				for _, other in pill.Parent:GetChildren() do
					if
						other:IsA("GuiObject")
						and other ~= pill
						and other.AbsolutePosition.X >= pill.AbsolutePosition.X
						and other.AbsolutePosition.X
							< pill.AbsolutePosition.X + pill.AbsoluteSize.X
					then
						error(`the tab runs over {other.Name}`)
					end
				end
				local tracks = cards("Track")
				if #tracks ~= 6 then
					error(`{#tracks} tracks, not 6`)
				end
				local ready = 0
				for _, card in tracks do
					local mid, prize = card.Middle, card.Reward
					if
						not (
							mid.Bar
							and mid.Count
							and mid.Top.Stars.Star5
							and prize:FindFirstChild("Amount")
						)
					then
						error(`{card.Name} misses a piece`)
					end
					if mid.AbsolutePosition.X + mid.AbsoluteSize.X > prize.AbsolutePosition.X then
						error(`{card.Name}: the bar runs into the prize`)
					end
					local claim = card:FindFirstChild("Claim")
					if claim then
						ready += 1
						if
							prize.AbsolutePosition.X + prize.AbsoluteSize.X
							> claim.AbsolutePosition.X
						then
							error(`{card.Name}: the prize runs into Claim`)
						end
					end
				end
				if ready ~= 2 then
					error(`{ready} Claims, not 2`)
				end
			end,
		},
		{
			"AchieveLookTitles",
			function()
				open()
				local list = find("Cards")
				list.CanvasPosition = Vector2.new(0, 10000)
				h.UIShim.advance(0.3)
				local titles = cards("Title")
				if #titles ~= 3 then
					error(`{#titles} titles, not 3`)
				end
				local last = titles[3]
				if
					last.AbsolutePosition.Y + last.AbsoluteSize.Y
					> list.AbsolutePosition.Y + list.AbsoluteSize.Y + 1
				then
					error("the last title stays out of view")
				end
			end,
		},
	},
	close = function()
		h.UI.setAwards(nil)
		h.UI.close("Quests")
		h.flag("achieveLook", false)
	end,
}
