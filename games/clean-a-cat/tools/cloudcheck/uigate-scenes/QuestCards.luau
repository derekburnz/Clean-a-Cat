--!nocheck
-- QuestCards (issue 4750, switch questCards). Derek 2026-12-27, with a picture: "make our quest system format like
-- this". The Quests window with Daily and Weekly side by side as coloured cards, dev's five dailies (one done, one of
-- each colour), three weeklies, the weekly crate and three award stars waiting. Fails when
--   QuestCards          Daily or Weekly is not in view (a computer, tablet or 844 px phone at the normal text size), a
--                       card misses its words, bar, count or reward, words do not fit their box, the two lists differ
--                       in height, or a time is not the one to its reset
--   QuestCardsTick      the Daily time stands still while the window is open, or the ticking builds pieces
--   QuestCardsEnd       the last card of each list cannot be scrolled into view
--   QuestCardsAllDone   a finished quest or the taken crate has no tick and no Done!
--   QuestCardsWeekTab   on a screen without two columns the Weekly tab does not show the crate and the weeklies
--   QuestCardsAwards    the window has another height on the Awards tab
--   QuestCardsKeep      a wash that moves one quest makes the other cards again, leaves that card's old count, or an
--                       opening does not start at the top of the lists
--   QuestCardsNoTime    an older server that sends no day's end leaves a wrong or empty time
local h = ...

local Workspace = game:GetService("Workspace")

local LEFT = 23 * 3600 + 55 * 60 + 7 -- Derek's picture: 23:55:07

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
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
		track("dirty", "Very dirty cats", "Mud", 6, 15, 1, false), -- six, as the game has (questRoom's taller window)
	},
	titles = {},
}

local function entry(id, progress, all)
	local QuestRules = h.UIShim.require("ReplicatedStorage.Shared.QuestRules")
	local q = QuestRules.get(id)
	local now = if all then q.goal else progress
	return {
		id = id,
		text = q.text,
		goal = q.goal,
		progress = now,
		coins = q.coins,
		weekly = id:sub(1, 1) == "w" and id:sub(1, 4) ~= "wash",
		done = now >= q.goal,
	}
end

-- `washed`: how far the first daily is, 1 of 2 without it
local function open(tab, all, noTime, washed)
	for _, flag in
		{
			"quests",
			"crateWindow",
			"questTabs",
			"dailyThree",
			"dailyFive",
			"crateRow",
			"questPassAwards",
			"passButton",
			"claimAll",
			"claimAllMiddle",
			"questClaimRow",
			"questPictures",
			"leakQuests",
			"barRound",
			"questCards",
		}
	do
		h.flag(flag, true)
	end
	local QuestViewRules = h.UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
	h.UI.setQuests(
		QuestViewRules.clean({
			entry("dirty2", washed or 1, all),
			entry("stars3x4", 0, all),
			entry("wash10", 6, all),
			entry("wash5", 5, all),
			entry("special1", 0, all),
			entry("wStars20", 4, all),
			entry("wSpecial2", 1, all),
			entry("wDirt4x10", 10, all),
		}),
		all == true,
		true,
		if noTime then nil else math.floor(Workspace:GetServerTimeNow()) + LEFT
	)
	h.UI.setAwards(AWARDS)
	h.UI.open("Quests")
	h.UI.questTab(tab)
	h.UIShim.advance(0.05) -- a frame (a wait here left QuestCardsKeep unfinished when the gate looked, issue 5128)
end

local function wide()
	local Comfort = h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
	return Workspace.CurrentCamera.ViewportSize.X >= 844 and Comfort.textAdded() == 0
end

local function cardsOf(list)
	local out = {}
	for _, child in list:GetChildren() do
		if child:IsA("Frame") and (child.Name == "Crate" or child.Name:match("^Quest%d")) then
			table.insert(out, child)
		end
	end
	table.sort(out, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return out
end

local function wantFits(where, label)
	if label.TextBounds.X > label.AbsoluteSize.X + 1 then
		error(
			`{where}: "{label.Text}" is {math.floor(label.TextBounds.X)} px in a box of {math.floor(
				label.AbsoluteSize.X
			)}`
		)
	end
end

local function wantCards(where, list, count)
	local cards = cardsOf(list)
	if #cards ~= count then
		error(`{where}: {#cards} cards in {list.Name}, not {count}`)
	end
	for _, card in cards do
		local mid = card:FindFirstChild("Middle")
		local say = mid and mid:FindFirstChild("Say")
		local bar = mid and mid:FindFirstChild("Bar")
		local n = mid and mid:FindFirstChild("Count")
		local reward = card:FindFirstChild("Reward")
		if not (say and bar and n and reward and reward:FindFirstChild("Icon", true)) then
			error(`{where}: {card.Name} misses its words, bar, count or reward`)
		end
		wantFits(where, say)
		wantFits(where, n)
		if
			bar.AbsolutePosition.Y < say.AbsolutePosition.Y
			or n.AbsolutePosition.Y < bar.AbsolutePosition.Y
		then
			error(`{where}: {card.Name} is not words, bar, count from the top`)
		end
		if
			n.AbsolutePosition.Y + n.AbsoluteSize.Y
			> card.AbsolutePosition.Y + card.AbsoluteSize.Y + 1
		then
			error(`{where}: {card.Name}'s count runs out of the card`)
		end
	end
	return cards
end

local function both(where)
	local daily, weekly = find("Cards"), find("WeekCards")
	if daily == nil then
		error(`{where}: no quest list`)
	end
	if weekly == nil then
		if wide() then
			error(`{where}: Weekly is not beside Daily`)
		end
		return daily, nil
	end
	if weekly.AbsolutePosition.X < daily.AbsolutePosition.X + daily.AbsoluteSize.X then
		error(`{where}: Weekly runs over Daily`)
	end
	if math.abs(weekly.AbsoluteSize.Y - daily.AbsoluteSize.Y) > 1 then
		error(`{where}: Weekly is {weekly.AbsoluteSize.Y} px tall, Daily {daily.AbsoluteSize.Y}`)
	end
	return daily, weekly
end

-- the Daily time as drawn: beside the Daily head, or on the line of the Daily tab
local function dayTime(where)
	local line = find("Resets")
	local column = find("Daily")
	local label = if column then column:FindFirstChild("Time", true) else line
	if label == nil then
		error(`{where}: no time to the daily reset`)
	end
	wantFits(where, label)
	return label
end

local function seconds(text)
	local hour, minute, second = text:match("(%d+):(%d%d):(%d%d)")
	return if hour then hour * 3600 + minute * 60 + second else nil
end

local function pieces()
	return #gui():GetDescendants()
end

local height = nil -- the window's height on the Quests tab, for the Awards scene

return {
	scenes = {
		{
			"QuestCards",
			function()
				open("today")
				h.UIShim.advance(1)
				local daily, weekly = both("QuestCards")
				wantCards("QuestCards", daily, 5)
				if weekly then
					wantCards("QuestCards", weekly, 4)
					local week = find("Weekly"):FindFirstChild("Time", true)
					wantFits("QuestCards", week)
					if not (week.Text:match("^%dd %d+h$") or seconds(week.Text)) then
						error(`QuestCards: the Weekly time says "{week.Text}"`)
					end
				end
				local left = seconds(dayTime("QuestCards").Text)
				if left == nil or left > LEFT or left < LEFT - 5 then
					error(`QuestCards: the Daily time says "{dayTime("QuestCards").Text}"`)
				end
				height = daily:FindFirstAncestor("Card").AbsoluteSize.Y
			end,
		},
		{
			"QuestCardsTick",
			function()
				open("today")
				h.UIShim.advance(1.5)
				local label = dayTime("QuestCardsTick")
				local before, had = seconds(label.Text), pieces()
				h.UIShim.advance(10)
				if dayTime("QuestCardsTick") ~= label then
					error("QuestCardsTick: the window was drawn again to move the time")
				end
				local moved = before - seconds(label.Text)
				if moved < 9 or moved > 11 then
					error(`QuestCardsTick: the Daily time moved {moved} s in 10`)
				end
				if pieces() > had then
					error(`QuestCardsTick: {pieces() - had} pieces more after 10 s`)
				end
			end,
		},
		{
			"QuestCardsEnd",
			function()
				open("today")
				h.UIShim.advance(1)
				local daily, weekly = both("QuestCardsEnd")
				for _, list in { daily, weekly } do
					list.CanvasPosition = Vector2.new(0, 10000)
					h.UIShim.advance(0.2)
					local cards = cardsOf(list)
					local last = cards[#cards]
					local over = last.AbsolutePosition.Y
						+ last.AbsoluteSize.Y
						- list.AbsolutePosition.Y
						- list.AbsoluteSize.Y
					if over > 1 then
						error(
							`QuestCardsEnd: the last card of {list.Name} stays {math.floor(over)} px out of view`
						)
					end
				end
			end,
		},
		{
			"QuestCardsAllDone",
			function()
				open("today", true)
				h.UIShim.advance(1)
				local daily, weekly = both("QuestCardsAllDone")
				for _, list in { daily, weekly } do
					for _, card in cardsOf(list) do
						if
							card.Middle.Count.Text ~= "Done!"
							or card.Reward:FindFirstChild("Amount")
						then
							error(`QuestCardsAllDone: {card.Name} does not read as done`)
						end
					end
				end
			end,
		},
		{
			"QuestCardsWeekTab",
			function()
				open("week")
				h.UIShim.advance(1)
				local list = find("WeekCards") or find("Cards")
				wantCards("QuestCardsWeekTab", list, 4)
			end,
		},
		{
			"QuestCardsAwards",
			function()
				open("awards")
				h.UIShim.advance(1)
				local list = find("Cards")
				local now = list:FindFirstAncestor("Card").AbsoluteSize.Y
				if height and math.abs(now - height) > 1 then
					error(`QuestCardsAwards: the window is {now} px tall, {height} on Quests`)
				end
			end,
		},
		{
			"QuestCardsKeep",
			function()
				open("today")
				h.UIShim.advance(1)
				local before = find("Cards")
				local first, second = cardsOf(before)[1], cardsOf(before)[2]
				before.CanvasPosition = Vector2.new(0, 40)
				h.UI.close("Quests")
				h.UIShim.advance(0.5)
				open("today", false, false, 2)
				h.UIShim.advance(1)
				local list = find("Cards")
				local cards = wantCards("QuestCardsKeep", list, 5)
				if cards[1].Middle.Count.Text ~= "Done!" then
					error(`QuestCardsKeep: the washed quest says "{cards[1].Middle.Count.Text}"`)
				end
				if find("WeekCards") == nil then
					return -- one list at a time: it is drawn again on every tab tap
				end
				if cards[1] == first or cards[2] ~= second then
					error("QuestCardsKeep: more than the washed quest's card was made again")
				end
				if list.CanvasPosition.Y > 0.5 then
					error("QuestCardsKeep: the window opened with its list scrolled")
				end
			end,
		},
		{
			"QuestCardsNoTime",
			function()
				open("today", false, true)
				h.UIShim.advance(1)
				local text = dayTime("QuestCardsNoTime").Text
				if text ~= "Tomorrow" and text ~= "New quests tomorrow" then
					error(`QuestCardsNoTime: the Daily time says "{text}"`)
				end
			end,
		},
	},
	close = function()
		h.UI.setAwards(nil)
		h.UI.close("Quests")
	end,
}
