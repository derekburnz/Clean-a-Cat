--!nocheck
-- QuestClaimRow (issue 3780, switches questClaimRow, questTight, dailyFive). Derek 2026-12-21: Claim all "in line with
-- the today/thisweek/awards just on the right of it not its own claim all row"; "too much space between today's
-- quests and make it 5 not 3"; This week "closer together not so spaced". The Quests window with five dailies and
-- three award stars waiting, on Today, This week and Awards: the Claim all sits in the tab row right of the last
-- pill, inside the row and the window, with no Claim all row of its own; the quest rows are stacked a row gap apart
-- from the top. Each scene fails when the button is missing, overlaps a pill, leaves the row, or the rows spread.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function track(id, name, icon, count, target, stars, ready)
	return {
		id = id,
		name = name,
		icon = icon,
		count = count,
		target = target,
		stars = stars,
		tiers = 4,
		reward = "100 coins",
		ready = ready,
	}
end

local AWARDS = {
	tracks = {
		track("wash", "Wash cats", "Paw", 10, 10, 0, true),
		track("bows", "Bow Master", "Bow", 10, 10, 1, true),
		track("coins", "Big Earner", "Coins", 1000, 1000, 0, true),
		track("pets", "Pet Finder", "Gift", 20, 40, 1, false),
		track("crates", "Open crates", "Crate", 4, 10, 1, false),
		track("dirty", "Very dirty cats", "Mud", 6, 15, 1, false), -- six, as the game has (questRoom)
	},
	titles = {},
}

local function entry(id, text, goal, progress, coins, weekly)
	return {
		id = id,
		text = text,
		goal = goal,
		progress = progress,
		coins = coins,
		weekly = weekly,
		done = progress >= goal,
	}
end

local function shown(inst)
	local node = inst
	while node and not node:IsA("PlayerGui") do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		if node:IsA("LayerCollector") and not node.Enabled then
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
	return nil
end

local function open(tab)
	h.flag("quests", true)
	h.flag("crateWindow", true)
	h.flag("questTabs", true)
	h.flag("dailyThree", true)
	h.flag("dailyFive", true)
	h.flag("crateRow", true)
	h.flag("questPassAwards", true)
	h.flag("passButton", true)
	h.flag("claimAll", true)
	h.flag("claimAllMiddle", true)
	h.flag("questClaimRow", true)
	h.flag("questTight", true)
	h.flag("questTabPics", true) -- as on dev: the pills keep a set width, so Claim all fits at Roblox's largest text
	local QuestViewRules = h.UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
	h.UI.setQuests(
		QuestViewRules.clean({
			entry("wash5", "Wash 5 customer cats", 5, 5, 50),
			entry("dirty2", "Wash 2 cats at dirt level 3 or 4", 2, 1, 60),
			entry("stars3x4", "Get 3 stars 4 times", 4, 0, 50),
			entry("bow3", "Put a bow on 3 cats", 3, 2, 40),
			entry("wash10", "Wash 10 customer cats", 10, 6, 90),
			entry("wStars20", "Get 3 stars on 20 cats", 20, 4, 300, true),
			entry("wSpecial2", "Wash 2 special visitors' cats", 2, 1, 300, true),
			entry("wDirt4x10", "Wash 10 cats at dirt level 4", 10, 3, 300, true),
		}),
		false,
		true
	)
	h.UI.setAwards(AWARDS)
	h.UI.open("Quests")
	h.UI.questTab(tab)
	task.wait()
end

local function inside(a, b, where, what)
	local a1, a2 = a.AbsolutePosition, a.AbsolutePosition + a.AbsoluteSize
	local b1, b2 = b.AbsolutePosition, b.AbsolutePosition + b.AbsoluteSize
	if a1.X < b1.X - 1 or a1.Y < b1.Y - 1 or a2.X > b2.X + 1 or a2.Y > b2.Y + 1 then
		error(
			`{where}: {what} leaves {b.Name} ({math.floor(a1.X)},{math.floor(a1.Y)} to {math.floor(
				a2.X
			)},{math.floor(a2.Y)} in {math.floor(b1.X)},{math.floor(b1.Y)} to {math.floor(b2.X)},{math.floor(
				b2.Y
			)})`
		)
	end
end

-- the right end of the last tab pill in `tabs`
local function pillsRight(tabs)
	local right = 0
	for _, child in tabs:GetChildren() do
		if child:IsA("TextButton") then
			right = math.max(right, child.AbsolutePosition.X + child.AbsoluteSize.X)
		end
	end
	return right
end

local function wantRow(where, awards)
	local top = find("ClaimAllTop")
	if top == nil then
		-- a tab row with no room even for the gift and count (big text on a small phone): the Awards tab keeps
		-- its own row, and only then
		local tabs = find("Tabs")
		local room = if tabs
			then tabs.AbsolutePosition.X + tabs.AbsoluteSize.X - pillsRight(tabs)
			else 999
		if room > 70 then
			error(`{where}: no Claim all in the tab row ({math.floor(room)} px free)`)
		end
		if awards and find("ClaimAllRow") == nil then
			error(`{where}: no room in the tab row and no Claim all row either`)
		end
		return
	end
	if find("ClaimAllRow") then
		error(`{where}: Claim all still has its own row`)
	end
	local tabs = top.Parent
	if tabs == nil or tabs.Name ~= "Tabs" then
		error(`{where}: Claim all is not in the tab row`)
	end
	local button = top:FindFirstChild("ClaimAll")
	if button == nil or button:FindFirstChild("Dot", true) == nil then
		error(`{where}: Claim all or its red count is missing`)
	end
	inside(button, tabs, where, "Claim all")
	if button.AbsolutePosition.X < pillsRight(tabs) + 4 then
		error(`{where}: Claim all overlaps the tab pills`)
	end
	local node = tabs.Parent
	while node and not node:IsA("ScreenGui") do
		if node:IsA("GuiObject") and node.ClipsDescendants then
			inside(button, node, where, "Claim all")
		end
		node = node.Parent
	end
end

-- rows a row gap apart (not spread): no gap between rows wider than a third of a row; `fromTop` also checks the
-- list starts at its top, with the first row or (cosmeticCrates, issue 4743) the day's crate card right above it.
-- This week's crate card comes first there, so it asks for no `fromTop`
local function wantTight(where, count, fromTop)
	local cards = find("Cards")
	if cards == nil then
		error(`{where}: no quest list`)
	end
	local rows, crate = {}, nil
	for _, child in cards:GetChildren() do
		if child:IsA("GuiObject") and child.Name == "DailyCrate" and child.Visible then
			crate = child
		end
		if child:IsA("GuiObject") and child.Name:match("^Quest%d") and child.Visible then
			table.insert(rows, child)
		end
	end
	if #rows ~= count then
		error(`{where}: {#rows} quest rows, not {count}`)
	end
	table.sort(rows, function(a, b)
		return a.AbsolutePosition.Y < b.AbsolutePosition.Y
	end)
	if crate then
		table.insert(rows, 1, crate) -- it must be first, and as close to the first quest as the quests to each other
		if crate.AbsolutePosition.Y > rows[2].AbsolutePosition.Y then
			error(`{where}: the day's crate is not over the quests`)
		end
	end
	for i = 2, #rows do
		local gap = rows[i].AbsolutePosition.Y
			- (rows[i - 1].AbsolutePosition.Y + rows[i - 1].AbsoluteSize.Y)
		if gap > rows[i].AbsoluteSize.Y / 3 then
			error(`{where}: {math.floor(gap)} px between quest rows {i - 1} and {i}`)
		end
	end
	local first = rows[1].AbsolutePosition.Y - cards.AbsolutePosition.Y
	if fromTop and first > rows[1].AbsoluteSize.Y / 3 then
		error(`{where}: the first row starts {math.floor(first)} px down the list`)
	end
end

-- The old quest rows and tabs these scenes check show only with questCards off (issue 4750; the new window's own scenes:
-- QuestCards.luau). Dev has the switch on, so it is held off here and put back.
local function oldRows(hold)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_questCards",
		not hold and storage:GetAttribute("UIGatePin_questCards") == true
	)
end

return {
	scenes = {
		{
			"QuestClaimRowToday",
			function()
				open("today")
				wantRow("QuestClaimRowToday", false)
				wantTight("QuestClaimRowToday", 5, true)
			end,
		},
		{
			"QuestClaimRowWeek",
			function()
				oldRows(true)
				open("week")
				wantRow("QuestClaimRowWeek", false)
				wantTight("QuestClaimRowWeek", 3, false)
			end,
		},
		{
			"QuestClaimRowAwards",
			function()
				oldRows(false)
				open("awards")
				wantRow("QuestClaimRowAwards", true)
			end,
		},
	},
	close = function()
		oldRows(false)
		-- this file's own new switches off again, so no later scene draws the Quests window with them
		h.flag("questClaimRow", false)
		h.flag("questTight", false)
		h.flag("dailyFive", false)
		h.UI.setAwards(nil)
		h.UI.close("Quests")
	end,
}
