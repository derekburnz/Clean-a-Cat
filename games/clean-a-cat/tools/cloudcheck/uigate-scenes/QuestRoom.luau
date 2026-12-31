--!nocheck
-- QuestRoom (issue 5340, switch questRoom). Derek 2026-12-30: "The top part of quests and banner is so big that we can
-- barely see any quests or weeklies ... You could also move the box to the right of the Roblox buttons in the top left and
-- then make it go to the top". The fullest top bar: three tabs, two award stars waiting. Fails when
--   QuestRoom         on a phone the lists take less of the screen's height than they must, the window covers Roblox's
--                     buttons or leaves the screen, a tab, the Claim all or the X runs over the next one, or words do not
--                     fit; on any other screen, when the title is gone or the window left its usual place
--   QuestRoomStill    on a phone, the window or its tabs move or change size on another tab, or after a close and an opening
--   QuestRoomOff      with the switch turned off the title and the usual place do not come back
local h = ...

local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local FLAG = "questRoom"
local shown = false

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function visible(inst)
	local node = inst
	while node and not node:IsA("PlayerGui") do
		if (node:IsA("GuiObject") and not node.Visible) or (node:IsA("LayerCollector") and not node.Enabled) then
			return false
		end
		node = node.Parent
	end
	return true
end

local function seek(name)
	for _, d in gui():GetDescendants() do
		if d.Name == name and visible(d) then
			return d
		end
	end
	return nil
end

local function find(name)
	return seek(name) or error(`no {name} in view`)
end

local function card()
	return find("Close").Parent
end

local function box(item)
	local at, size = item.AbsolutePosition + GuiService:GetGuiInset(), item.AbsoluteSize
	return { x1 = at.X, y1 = at.Y, x2 = at.X + size.X, y2 = at.Y + size.Y }
end

local function phone()
	local Kit = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit")
	local _, short = Kit.screenScale()
	return short and game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
end

local function set(on)
	game:GetService("ReplicatedStorage"):SetAttribute(
		h.UIShim.require("ReplicatedStorage.Shared.LiveFlags").ATTRIBUTE_PREFIX .. FLAG,
		on
	)
end

local function quest(id, progress)
	local q = h.UIShim.require("ReplicatedStorage.Shared.QuestRules").get(id)
	return {
		id = id,
		text = q.text,
		goal = q.goal,
		progress = progress,
		coins = q.coins,
		weekly = q.coins >= 200,
		done = progress >= q.goal,
	}
end

local function open(on)
	shown = true
	for _, flag in
		{
			"quests",
			"crateWindow",
			"questTabs",
			"dailyFive",
			"crateRow",
			"questCards",
			"questPictures",
			"questPassAwards",
			"passButton",
			"claimAll",
			"claimAllMiddle",
			"questClaimRow",
			"achieveLook",
			"titlesTab",
			"windowFit",
			"windowBig",
			"windowSteady",
			-- as in live: without these a small tablet opens the window smaller, its tabs under 44 px (issue 5382)
			"windowCentre",
			"windowRoom",
			"tabRowStill",
			"tabRowWide",
			"tabRowFirst",
			"tabFrame",
			"tabFrameFirst",
			"menuFrame",
		}
	do
		h.flag(flag, true)
	end
	set(on)
	h.UI.setQuests({
		quest("dirty2", 1),
		quest("stars3x4", 0),
		quest("wash10", 6),
		quest("wash5", 5),
		quest("special1", 0),
		quest("wStars20", 4),
		quest("wSpecial2", 1),
		quest("wDirt4x10", 9),
	}, false, true, math.floor(Workspace:GetServerTimeNow()) + 50000)
	local TitleRules = h.UIShim.require("ReplicatedStorage.Shared.TitleRules")
	local rows, titles = {}, {}
	for index, t in { { "wash", "Sponge", "Wash cats" }, { "stars", "Star", "Great washes" }, { "bows", "Bow", "Tie bows" } } do
		table.insert(rows, {
			key = t[1],
			icon = t[2],
			text = t[3],
			tier = 3,
			count = if index <= 2 then 25 else 12,
			from = 0,
			target = 25,
			ready = index <= 2,
			coins = 200,
		})
	end
	for _, t in TitleRules.TITLES do
		table.insert(titles, { key = t.key, owned = t.tier <= 3, worn = false })
	end
	h.UI.setAwards({ rows = rows, titleEntries = TitleRules.cleanEntries(titles) })
	h.UI.open("Quests")
	h.UI.questTab("today")
	h.UIShim.advance(1)
end

local function wantRow(where)
	local pieces = { find("Close") }
	for _, piece in find("TabToday").Parent:GetChildren() do
		if piece:IsA("GuiObject") and piece.Name ~= "Push" and piece.Name ~= "Resets" then
			table.insert(pieces, piece)
		end
	end
	if #pieces < 4 then
		error(`{where}: {#pieces - 1} tabs`)
	end
	table.sort(pieces, function(a, b)
		return a.AbsolutePosition.X < b.AbsolutePosition.X
	end)
	for index = 2, #pieces do
		local over = box(pieces[index - 1]).x2 - box(pieces[index]).x1
		if over > 0 then
			error(`{where}: {pieces[index - 1].Name} runs {over} px over {pieces[index].Name}`)
		end
	end
	if pieces[#pieces].Name ~= "Close" then
		error(`{where}: {pieces[#pieces].Name} is right of the X`)
	end
end

local function same(where, before)
	local now = { card = box(card()), tab = box(find("TabAwards")) }
	for name, was in before do
		for side, at in was do
			if math.abs(at - now[name][side]) > 1 then
				error(`{where}: the {name}'s {side} went from {at} to {now[name][side]}`)
			end
		end
	end
end

return {
	scenes = {
		{
			"QuestRoom",
			function()
				open(true)
				if not phone() then
					if not card().Stack.Band.Title.Visible or find("TabToday").Parent.Parent.Name == "Band" then
						error("QuestRoom: a screen that is no phone lost its title")
					end
					return
				end
				wantRow("QuestRoom")
				if h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort").textAdded() == 0 then
					find("ClaimAllTop") -- two stars wait
				end
				local at, screen = box(card()), Workspace.CurrentCamera.ViewportSize
				local bar = GuiService:GetGuiInset().Y
				local layer = card().Parent.Parent
				local buttons = layer:FindFirstAncestorOfClass("ScreenGui").AbsolutePosition.X + GuiService.TopbarInset.Min.X
				if at.y1 < bar and at.x1 < buttons then
					error(`QuestRoom: the window's corner ({at.x1}, {at.y1}) is over Roblox's buttons`)
				end
				if at.y1 < 0 or at.y2 > screen.Y or at.x1 < layer.AbsolutePosition.X or at.x2 > box(layer).x2 then
					error("QuestRoom: the window leaves the screen")
				end
				local beside = at.y1 < bar
				if screen.X >= 844 and seek("WeekCards") and not beside then
					error("QuestRoom: the window is not beside Roblox's buttons")
				end
				-- before: 139 px of 390 (0.36), 124 of 375 (0.33) and 144 of 338 (0.43)
				local list = find("Cards")
				local share, least = list.AbsoluteSize.Y / screen.Y, if beside then 0.7 else 0.55
				if share < least then
					error(`QuestRoom: the list has {math.floor(share * 100)} % of the screen's height, not {least * 100}`)
				end
				for _, d in card():GetDescendants() do
					if d:IsA("TextLabel") and visible(d) and d.Text ~= "" and d.TextBounds.X > d.AbsoluteSize.X + 1 then
						error(`QuestRoom: "{d.Text}" does not fit its box`)
					end
				end
			end,
		},
		{
			"QuestRoomStill",
			function()
				open(true)
				if not phone() then
					return -- questRoom changes nothing there: TabRowStillQuests holds that window still (issue 5382)
				end
				local before = { card = box(card()), tab = box(find("TabAwards")) }
				for _, tab in { "awards", "titles", "today" } do
					h.UI.questTab(tab)
					h.UIShim.advance(0.5)
					same(`QuestRoomStill {tab}`, before)
				end
				h.UI.close("Quests")
				h.UIShim.advance(0.5)
				h.UI.open("Quests")
				h.UIShim.advance(1)
				same("QuestRoomStill opened again", before)
			end,
		},
		{
			"QuestRoomOff",
			function()
				open(true)
				set(false)
				open(false)
				local band = card().Stack.Band
				if not band.Title.Visible or band:FindFirstChild("Tabs") or find("TabToday").Parent.Name ~= "Tabs" then
					error("QuestRoomOff: the title did not come back")
				end
				if box(card()).y1 < GuiService:GetGuiInset().Y then
					error("QuestRoomOff: the window stayed at the top")
				end
			end,
		},
	},
	close = function()
		if not shown then
			return
		end
		set(nil)
		h.UI.setAwards(nil)
		h.UI.close("Quests")
	end,
}
