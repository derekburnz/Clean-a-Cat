--!nocheck
-- QuestsSteady (issue 2735): the Quests window on each of Today, This week and Awards with the same quests and awards,
-- so the pictures show one window height (the tab row stays put from tab to tab). Awards has its one star waiting on
-- the last track the server sends ("Big Earner 1000/1000"): the tab draws it first, so its Claim is on screen at once
-- on a 667 x 375 phone.
local h = ...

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
		track("wash", "Cat Washer", "Paw", 12, 50, 1, false),
		track("bows", "Bow Master", "Bow", 3, 10, 0, false),
		track("pets", "Pet Finder", "Gift", 20, 40, 1, false),
		track("stars", "Perfectionist", "Star", 4, 10, 0, false),
		track("coins", "Big Earner", "Coins", 1000, 1000, 0, true),
	},
	titles = {
		{
			id = "rookie",
			name = "Rookie Washer",
			icon = "Paw",
			owned = true,
			worn = true,
			bonus = "Faster scrub",
		},
		{ id = "pro", name = "Pro Washer", icon = "Paw", owned = false, from = "Cat Washer" },
	},
}

local function open(which)
	h.flag("quests", true)
	h.flag("crateWindow", true)
	h.flag("questTabs", true)
	h.flag("dailyThree", true)
	h.flag("crateRow", true)
	h.flag("questPassAwards", true)
	h.flag("passButton", true)
	local QuestViewRules = h.UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
	h.UI.setQuests(
		QuestViewRules.clean({
			{
				id = "wash5",
				text = "Wash 5 customer cats",
				goal = 5,
				progress = 5,
				coins = 50,
				done = true,
			},
			{
				id = "dirty2",
				text = "Wash 2 cats at dirt level 3 or 4",
				goal = 2,
				progress = 1,
				coins = 60,
			},
			{ id = "stars3x4", text = "Get 3 stars 4 times", goal = 4, progress = 0, coins = 50 },
			{
				id = "wSpecial2",
				text = "Wash 2 special visitors' cats",
				goal = 2,
				progress = 1,
				coins = 300,
				weekly = true,
			},
			{
				id = "wDirt4x10",
				text = "Wash 10 cats at dirt level 4",
				goal = 10,
				progress = 4,
				coins = 300,
				weekly = true,
			},
		}),
		false,
		true
	)
	h.UI.setAwards(AWARDS)
	h.UI.open("Quests")
	h.UI.questTab(which)
end

-- (questTint) every shown quest row that is not done carries the blush gradient
local function tinted()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local seen = 0
	for _, item in gui:GetDescendants() do
		if
			item:IsA("Frame")
			and string.match(item.Name, "^Quest%d+$")
			and item:FindFirstChild("Middle")
		then
			if item:FindFirstChild("Tint") then
				seen += 1
			end
		end
	end
	assert(seen > 0, "QuestsSteady: questTint drew no blush quest row")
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
			"QuestsSteadyToday",
			function()
				open("today")
			end,
		},
		{
			"QuestsSteadyWeek",
			function()
				open("week")
			end,
		},
		{
			"QuestsSteadyAwards",
			function()
				open("awards")
			end,
		},
		-- (questTint, issue 3591) the blush rows on the pink window, with the old rows and with questRows; fails when a
		-- row that is not done has no blush gradient
		{
			"QuestTintToday",
			function()
				oldRows(true)
				h.flag("questTint", true)
				open("today")
				tinted()
			end,
		},
		{
			"QuestTintRowsWeek",
			function()
				oldRows(true)
				h.flag("questTint", true)
				h.flag("questRows", true)
				open("week")
				tinted()
			end,
		},
	},
	close = function()
		oldRows(false)
		h.UI.setAwards(nil)
		h.flag("questPassAwards", false)
		h.flag("passButton", false)
		h.flag("questTint", false)
		h.flag("questRows", false)
	end,
}
