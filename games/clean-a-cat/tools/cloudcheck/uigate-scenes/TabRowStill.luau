--!nocheck
-- TabRowStill (issue 2763, switch tabRowStill): the windows of one tab group, opened in turn, keep their tab row (the
-- title band) at one height on the screen, and Quests keeps its height from tab to tab with more daily quests than fit
-- (windowBig grew the first tab's list and not the next one's: 22 px shorter on the iPad mini). Each scene opens the
-- tabs in turn and fails (a script error) when a band moves more than half a pixel; a group whose windows this size or
-- switch state does not have is left out. (tabRowWide, issue 2837) The tab row's left edge is compared too: Settings to
-- Profile slid 39 to 150 px across and Play gifts to Free cat 30 to 42 px, as each window had its own width.
local h = ...

-- the screen y of the open window `name`'s title band, its card's height and its tab row's left edge, or nil
local function band(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if piece.Name == "Band" then
			local layer = piece.Parent
			while layer and layer.Name ~= name do
				layer = layer.Parent
			end
			if layer and layer.Visible then
				local tabs = piece:FindFirstChild("Tabs")
				return piece.AbsolutePosition.Y,
					piece.Parent.Parent.AbsoluteSize.Y,
					if tabs then tabs.AbsolutePosition.X else -1,
					if tabs then tabs.AbsolutePosition.Y else -1,
					if tabs then tabs.AbsoluteSize.Y else -1
			end
		end
	end
	return nil
end

-- each switch as it was before these scenes turned it on, put back in close (later scene files, WindowFit,
-- WindowTabRow and ZWindowBig among them, see the window widths they would without this file)
local before = {}
local function turnOn(name)
	if before[name] == nil then
		before[name] = game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
			== true
	end
	h.flag(name, true)
end

-- the open window `name`'s layer (the frame UI.onOpened hands WindowTabs), or nil
local function layerOf(name)
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	for _, piece in gui:GetDescendants() do
		if
			piece.Name == name
			and piece:IsA("GuiObject")
			and piece.Visible
			and piece:FindFirstChild("Band", true)
		then
			return piece
		end
	end
	return nil
end

local function still(steps, extra)
	for _, name in { "windowFit", "windowCentre", "windowBig", "tabRowStill", "tabRowWide" } do
		turnOn(name)
	end
	for _, name in extra or {} do
		turnOn(name)
	end
	local seen = {}
	for _, step in steps do
		if step.tab then
			h.UI.questTab(step.tab)
		elseif step.build then
			h.UIShim
				.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
				.choose(step.build)
		else
			h.UI.open(step.open)
		end
		if step.popAt then
			-- (tabRowPop, issue 3004) Studio lays the row a frame or two after the open, while the window still pops
			-- in (Motion.popIn, 85 % to full size), and not at the same moment each time: lay it again that far in
			h.UIShim.advance(step.popAt)
			local layer = layerOf(step.open)
			if layer then
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.WindowTabs")
					.show(step.open, layer)
			end
		end
		h.UIShim.advance(1)
		local y, height, x, tabsY, tabsH =
			band(step.open or (if step.build then "Build" else "Quests"))
		if y == nil or (x < 0 and step.tab == nil and step.build == nil) then
			return -- this size or state has no such window, or no tab row in its band (hudQuick off)
		end
		table.insert(seen, {
			what = step.open or step.tab or step.build,
			y = y,
			height = height,
			x = x,
			tabsY = tabsY,
			tabsH = tabsH,
		})
	end
	for _, s in seen do
		-- (tabRowPop, issue 3004) the row's 44 px taps too: sized from the band while the window still popped in, each
		-- open's taps were a different height, and the row, centred in the band, moved 2 to 3 px on a Galaxy A06
		local moved = math.abs(s.y - seen[1].y) > 0.5
			or math.abs(s.x - seen[1].x) > 0.5
			or math.abs(s.tabsY - seen[1].tabsY) > 0.5
			or math.abs(s.tabsH - seen[1].tabsH) > 0.5
		local grew = (steps[#steps].tab ~= nil or steps[#steps].build ~= nil)
			and math.abs(s.height - seen[1].height) > 0.5
		if moved or grew then
			local parts = {}
			for _, t in seen do
				table.insert(
					parts,
					string.format(
						"%s x %.1f y %.1f h %.1f tabs y %.1f h %.1f",
						t.what,
						t.x,
						t.y,
						t.height,
						t.tabsY,
						t.tabsH
					)
				)
			end
			error("tabRowStill: the tab row moved: " .. table.concat(parts, ", "))
		end
	end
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

local function openQuests()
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
			{ id = "more1", text = "Wash 3 cats with bubbles", goal = 3, progress = 0, coins = 50 },
			{ id = "more2", text = "Brush 4 cats", goal = 4, progress = 1, coins = 50 },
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
end

return {
	scenes = {
		{
			"TabRowStillUpgrade",
			function()
				h.hud(true)
				turnOn("shopOnly")
				still({
					{ open = "Build" },
					{ open = "Supplies" },
					{ open = "Build" },
					{ open = "Supplies" },
				})
			end,
		},
		{
			-- (issue 2860) the Upgrade window's own tabs, from the first tap after it opens (iPad: 30 px on the first)
			"TabRowStillBuildTabs",
			function()
				h.hud(true)
				for _, name in
					{
						"buildWindow",
						"buildTabs",
						"buildTabPics",
						"builds",
						"tubBuilds",
						"dirtLevels",
						"toolsBoard",
						"bowTiers",
					}
				do
					turnOn(name)
				end
				local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
				local function isOn(name)
					return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
						== true
				end
				local rows = BuildViewRules.markShort(
					BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn, 2, {}),
					50000
				)
				rows[#rows].group = "decor"
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")
					.choose("Build")
				h.UI.setBuild(
					rows,
					BuildViewRules.markShort(
						BuildViewRules.upgrades(isOn, function(id)
							return id == "BubbleSoap"
						end, "Ribbon"),
						50000
					)
				)
				still({
					{ open = "Build" },
					{ build = "Decor" },
					{ build = "Upgrades" },
					{ build = "Build" },
					{ build = "Decor" },
				})
			end,
		},
		{
			"TabRowStillSettings",
			function()
				h.hud(true)
				still({ { open = "Settings" }, { open = "Profile" }, { open = "Settings" } })
			end,
		},
		{
			-- (tabRowPop, issue 3004) the row laid while the window pops in, at a different moment on each open: Studio's
			-- Galaxy A06 drew the taps 53 then 48 px tall and the row moved 2 to 3 px from Settings to Profile
			"TabRowStillPop",
			function()
				h.hud(true)
				still({
					{ open = "Settings", popAt = 0.02 },
					{ open = "Profile", popAt = 0.08 },
					{ open = "Settings", popAt = 0.05 },
				}, { "springUi", "windowTabRow", "tabRowPop" })
			end,
		},
		{
			"TabRowStillGifts",
			function()
				h.hud(true)
				-- the free cat's tab shows while the gift stand is lit and its pet not yet taken
				local player = game:GetService("Players").LocalPlayer
				player:SetAttribute("GiftLit", true)
				player:SetAttribute("GiftClaimed", false)
				still({ { open = "PlayGifts" }, { open = "Gift" }, { open = "PlayGifts" } })
			end,
		},
		{
			-- (tabRowWide) the narrower and shorter window first: its card takes the group's width before the wider one
			-- opens, and (issue 2852) hangs where the taller one fits
			"TabRowStillProfileFirst",
			function()
				h.hud(true)
				still({ { open = "Profile" }, { open = "Settings" }, { open = "Profile" } })
			end,
		},
		{
			"TabRowStillGiftFirst",
			function()
				h.hud(true)
				local player = game:GetService("Players").LocalPlayer
				player:SetAttribute("GiftLit", true)
				player:SetAttribute("GiftClaimed", false)
				-- (issue 3852) a gift no one has claimed yet, as the attributes say: an earlier scene's card
				-- (GiftVerifyOwned's owned gift, when a picked subset runs it just before) left a 57 px band
				h.UI.setGift({ lit = true, favourite = false, group = false, claimed = false })
				still({ { open = "Gift" }, { open = "PlayGifts" }, { open = "Gift" } })
			end,
		},
		{
			-- (hudDeclutter) Looks is a tab of Pets; Pets first, then back and forth (issue 2852)
			"TabRowStillPets",
			function()
				h.hud(true)
				turnOn("petsIcon")
				turnOn("topIconRow")
				turnOn("hudDeclutter")
				still({
					{ open = "Pets" },
					{ open = "Cosmetics" },
					{ open = "Pets" },
					{ open = "Cosmetics" },
				})
			end,
		},
		{
			-- (issue 2852) the first tab tap after Quests opens, with no tap before it
			"TabRowStillQuestsFirstTap",
			function()
				h.hud(true)
				openQuests()
				still({
					{ open = "Quests" },
					{ tab = "week" },
					{ tab = "awards" },
					{ tab = "today" },
				})
			end,
		},
		{
			"TabRowStillQuests",
			function()
				h.hud(true)
				openQuests()
				h.UIShim.advance(1)
				still({ { tab = "today" }, { tab = "week" }, { tab = "awards" }, { tab = "today" } })
			end,
		},
	},
	close = function()
		local player = game:GetService("Players").LocalPlayer
		player:SetAttribute("GiftLit", nil)
		player:SetAttribute("GiftClaimed", nil)
		h.UI.setAwards(nil)
		h.flag("questPassAwards", false)
		h.flag("passButton", false)
		for name, was in before do
			h.flag(name, was)
		end
		table.clear(before)
	end,
}
