--!nocheck
-- QuestClaimOne (issue 3910, switch questClaimOne). Derek 2026-12-22: "even if there is only 1 thing to claim in quests
-- show the claim all button". The Quests window with one award star waiting shows Claim all with a red 1 at the right
-- end of the tab row, on Today and Awards; with none waiting there is no Claim all.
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

local function awards(ready)
	return {
		tracks = {
			track("wash", "Wash cats", "Paw", if ready then 10 else 6, 10, 0, ready),
			track("bows", "Bow Master", "Bow", 4, 10, 1, false),
			track("coins", "Big Earner", "Coins", 700, 1000, 0, false),
			track("pets", "Pet Finder", "Gift", 20, 40, 1, false),
			track("crates", "Open crates", "Crate", 4, 10, 1, false),
			track("dirty", "Very dirty cats", "Mud", 6, 15, 1, false), -- six, as the game has (questRoom)
		},
		titles = {},
	}
end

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

local function open(tab, ready)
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
	h.flag("questClaimOne", true)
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
	h.UI.setAwards(awards(ready))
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
	local one = false
	for _, d in button:GetDescendants() do
		one = one or (d:IsA("TextLabel") and d.Text == "1")
	end
	if not one then
		error(`{where}: the red count does not say 1`)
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

return {
	scenes = {
		{
			"QuestClaimOneToday",
			function()
				open("today", true)
				wantRow("QuestClaimOneToday", false)
			end,
		},
		{
			"QuestClaimOneAwards",
			function()
				open("awards", true)
				wantRow("QuestClaimOneAwards", true)
			end,
		},
		{
			"QuestClaimOneNone",
			function()
				open("awards", false)
				if find("ClaimAllTop") or find("ClaimAllRow") then
					error("QuestClaimOneNone: Claim all shows with nothing to claim")
				end
			end,
		},
	},
	close = function()
		h.UI.setAwards(nil)
		h.UI.close("Quests")
	end,
}
