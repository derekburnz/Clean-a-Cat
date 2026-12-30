--!nocheck
-- TitlesTab (issues 5220 and 5308, switch titlesTab). Derek 2026-12-29: "make a better section for titles inside quests (have it
-- have its own tab so it can be found)". Fails when
--   TitlesTab        the tab is missing, does not say Titles or a pill runs over the next or out of the row (two stars
--                    wait, so Claim all wants its room too), a title is still on the Achievements tab, the tiles are
--                    not one size or not owned first, or a word does not fit
--   TitlesTabLast    the last title cannot be scrolled to, or wearing a title jumps the list back to the top
--   TitlesTabNone    with no title won, the top card offers Take off, or a locked tile can be pressed
local h = ...

local shown = false

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local function visible(inst)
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

local TRACKS = {
	{ "wash", "Sponge", "Wash cats", 6 },
	{ "stars", "Star", "Great washes", 3 },
	{ "coins", "Coins", "Earn coins", 7 },
	{ "crates", "Crate", "Open crates", 2 },
	{ "dirty", "Mud", "Very dirty cats", 1 },
	{ "bows", "Bow", "Tie bows", 4 },
}

-- what the server sends: the rows, and every title with the ones those stars give owned
local function send(worn, none)
	local TitleRules = h.UIShim.require("ReplicatedStorage.Shared.TitleRules")
	local rows, titles, won = {}, {}, {}
	for index, t in TRACKS do
		won[t[1]] = if none then 0 else t[4]
		table.insert(rows, {
			key = t[1],
			icon = t[2],
			text = t[3],
			tier = won[t[1]],
			count = if index <= 2 then 25 else 12,
			from = 0,
			target = 25,
			ready = index <= 2,
			coins = 200,
		})
	end
	for _, t in TitleRules.TITLES do
		table.insert(titles, { key = t.key, owned = won[t.track] >= t.tier, worn = t.key == worn })
	end
	h.UI.setAwards({ rows = rows, titleEntries = TitleRules.cleanEntries(titles) })
end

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

local function open(worn, none)
	shown = true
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
			"titlesTab",
		}
	do
		h.flag(flag, true)
	end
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
	send(worn, none)
	h.UI.open("Quests")
	h.UI.questTab("titles")
	h.UIShim.advance(3)
end

local function tiles()
	local out = {}
	for _, d in find("Cards"):GetDescendants() do
		if d:IsA("TextButton") and d.Name:match("^Title%d") then
			table.insert(out, d)
		end
	end
	table.sort(out, function(a, b)
		local p, q = a.AbsolutePosition, b.AbsolutePosition
		return if math.abs(p.Y - q.Y) > 1 then p.Y < q.Y else p.X < q.X
	end)
	return out
end

return {
	scenes = {
		{
			"TitlesTab",
			function()
				open("coins7")
				local pill = find("TabTitles")
				if pill.Label.Text ~= "Titles" then
					error(`the tab says "{pill.Label.Text}"`)
				end
				local row = pill.Parent
				local pieces = {}
				for _, piece in row:GetChildren() do
					if piece:IsA("GuiObject") and piece.Name ~= "Push" then
						table.insert(pieces, piece)
					end
				end
				table.sort(pieces, function(a, b)
					return a.AbsolutePosition.X < b.AbsolutePosition.X
				end)
				for index, piece in pieces do
					local right = piece.AbsolutePosition.X + piece.AbsoluteSize.X
					local limit = if pieces[index + 1]
						then pieces[index + 1].AbsolutePosition.X
						else row.AbsolutePosition.X + row.AbsoluteSize.X + 1
					if right > limit then
						error(`{piece.Name} runs {right - limit} px too far in the tab row`)
					end
				end
				-- 7 owned, then the next one of the five achievements that still have one
				local all = tiles()
				if #all ~= 12 then
					error(`{#all} titles, not 12`)
				end
				for index, tile in all do
					if tile.AbsoluteSize ~= all[1].AbsoluteSize then
						error(`{tile.Name} is not the size of the first tile`)
					end
					local owned = tile.State:FindFirstChild("Stars") == nil
					if owned ~= (index <= 7) then
						error(`tile {index} is in the wrong section`)
					end
				end
				for _, d in find("Cards"):GetDescendants() do
					if d:IsA("TextLabel") then
						if d.Text == "" then
							error(`{d:GetFullName()} has no words`)
						elseif d.TextBounds.X > d.AbsoluteSize.X + 1 then
							error(`"{d.Text}" does not fit its box`)
						end
					end
				end
				if find("Wearing").Middle.Name == nil or seek("TakeOff") == nil then
					error("the worn title has no Take off")
				end
				h.UI.questTab("awards")
				h.UIShim.advance(0.3)
				if seek("TitlesHead") then
					error("the titles are still under the achievements")
				end
				h.UI.questTab("titles")
			end,
		},
		{
			"TitlesTabLast",
			function()
				open("coins7")
				local list = find("Cards")
				list.CanvasPosition = Vector2.new(0, 10000)
				h.UIShim.advance(0.3)
				local at = list.CanvasPosition.Y
				local all = tiles()
				local last = all[#all]
				if
					last.AbsolutePosition.Y + last.AbsoluteSize.Y
					> list.AbsolutePosition.Y + list.AbsoluteSize.Y + 1
				then
					error("the last title stays out of view")
				end
				send("bows3")
				h.UIShim.advance(0.3)
				local now = find("Cards").CanvasPosition.Y
				if at < 10 or math.abs(now - at) > 2 then
					error(`the list jumped from {at} to {now} when a title was worn`)
				end
			end,
		},
		{
			"TitlesTabNone",
			function()
				open(nil, true)
				if seek("TakeOff") then
					error("Take off with no title on")
				end
				for _, tile in tiles() do
					if tile.Active or tile:FindFirstChild("Wear", true) then
						error(`{tile.Name} is locked and can be pressed`)
					end
				end
			end,
		},
	},
	close = function()
		if not shown then
			return
		end
		h.UI.setAwards(nil)
		h.UI.close("Quests")
	end,
}
