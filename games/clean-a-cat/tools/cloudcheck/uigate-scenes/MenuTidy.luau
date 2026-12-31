--!nocheck
-- MenuTidy (issue 4372, switch menuTidy): small faults seen by eye in the menus, one scene each. Each fails with
-- the switch off at the sizes where the fault shows: the red count over "Claim all" (CatPass, phones), the coin under
-- the number (Quests, This week, phones), shards off their tile (Snow Globe), words at the top of a Supplies row
-- (tablet and PC), a number drawn over its label (Profile), a reward line past its room (Index, phones), "safe" cut
-- (Expeditions, the smallest phone), an empty Pets window with no picture, the last row of an expedition's card over its
-- foot, "Expeditions full" over its button, and a helper's empty note cut beside two boxes (all the smallest phone).
-- Also the "Start over?" confirm over the window's X, and "Your pets" not level with Fuse all (tablet and PC).
-- The Big ones are drawn with Roblox's largest text.
local h = ...

local opened = nil

local function gui()
	return game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

local GuiService = game:GetService("GuiService")
local TEXT = GuiService.PreferredTextSize -- the size's own, put back after a scene with the largest text
-- the gate draws words at its size's own text setting, so a scene that asks for the largest text grows them itself
local GROW = if TEXT == Enum.PreferredTextSize.Largest then 1 else 1.5

local function on(keys)
	h.UIShim.setTextSize(nil)
	h.flag("menuTidy", true)
	h.flag("textSizeFit", true)
	h.flag("bigTextMenus", true) -- words that outgrow their box with the largest text (phonecomfort) are its part
	for _, key in keys do
		h.flag(key, true)
	end
end

local function open(name)
	opened = name
	h.UI.open(name)
	h.UIShim.advance(0.6)
	return h.UI.windowFrame(name)
end

-- where a label's words are drawn, real px: left, top, right, bottom
local function drawn(label)
	local at, size, words = label.AbsolutePosition, label.AbsoluteSize, label.TextBounds
	local side = if label.TextXAlignment == Enum.TextXAlignment.Left
		then 0
		elseif label.TextXAlignment == Enum.TextXAlignment.Right then 1
		else 0.5
	local left = at.X + (size.X - words.X) * side
	local top = at.Y + (size.Y - words.Y) / 2
	return left, top, left + words.X, top + words.Y
end

local function phone()
	local _, short =
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Kit").screenScale()
	return short
end

local function quest(id, text, goal, progress, coins)
	return {
		id = id,
		text = text,
		goal = goal,
		progress = progress,
		coins = coins,
		weekly = true,
		done = progress >= goal,
	}
end

local DESK = {
	"catHotel",
	"expansionDoor",
	"hotelExpeditions",
	"expeditionBoard",
	"expeditionDesk",
	"expeditionPics",
}

local function crew()
	local pets = {}
	for id, kind in { "Clover", "Ghost", "Ooze", "Glitch", "Angler", "Nebula" } do
		pets[id] = { id = id, kind = kind, star = 1 }
	end
	return pets
end

-- both crews out, Hard and Extreme locked: every kind of card, and no free crew to send
local function away()
	local t = os.time()
	return {
		open = true,
		wins = { easy = 3, medium = 1 },
		crews = {
			["1"] = { key = "medium", pets = { 1, 2 }, startAt = t - 900, endsAt = t + 900 },
			["2"] = { key = "easy", pets = { 3 }, startAt = t - 300, endsAt = t + 300 },
		},
		now = t,
		nextBow = "Silk",
	}
end

-- past a result card a scene before this one left up
local function toBoard(window)
	for _ = 1, 4 do
		if h.UI.expeditionLook() ~= "result" then
			break
		end
		h.UIShim.fire(h.UIShim.eventOf(window:FindFirstChild("Done", true), "Activated"))
	end
end

return {
	scenes = {
		{
			"MenuTidyPassClaim",
			function()
				on({ "catPass", "catPassPaid", "christmasEvent", "passLayout" })
				workspace:SetAttribute("ChristmasOn", true)
				h.UI.setCatPass({
					season = 1,
					daysLeft = 23,
					points = 1270,
					level = 12,
					inLevel = 70,
					free = { ["1"] = true },
					paid = { ["1"] = true, ["2"] = true },
					owned = true,
					paidOn = true,
				}, nil, true)
				local all = open("CatPass"):FindFirstChild("ClaimAll", true)
				local count = all:FindFirstChild("Count", true)
				if not (count and count.Visible) then
					error("MenuTidyPassClaim: no count on Claim all")
				end
				local words = all:FindFirstChild("InkWords") or all
				local pad = all:FindFirstChildOfClass("UIPadding")
				local right
				if words == all then
					local room = all.AbsoluteSize.X
						- (
							if pad
								then (pad.PaddingRight.Offset + pad.PaddingLeft.Offset)
									* all.AbsoluteSize.X
									/ all.Size.X.Offset
								else 0
						)
					right = all.AbsolutePosition.X
						+ (if pad
							then pad.PaddingLeft.Offset * all.AbsoluteSize.X / all.Size.X.Offset
							else 0)
						+ (room + all.TextBounds.X) / 2
				else
					local _, _, edge = drawn(words)
					right = edge
				end
				if right > count.AbsolutePosition.X then
					error("MenuTidyPassClaim: the count covers the words Claim all")
				end
			end,
		},
		{
			"MenuTidyWeek",
			function()
				on({ "quests", "crateWindow", "questTabs", "crateRow", "questPassAwards" })
				local QuestViewRules = h.UIShim.require("ReplicatedStorage.Shared.QuestViewRules")
				h.UI.setQuests(
					QuestViewRules.clean({
						quest("wStars20", "Get 3 stars on 20 cats", 20, 4, 300),
						quest("wSpecial2", "Wash 2 special visitors' cats", 2, 1, 300),
						quest("wDirt4x10", "Wash 10 cats at dirt level 4", 10, 3, 300),
					}),
					false,
					true
				)
				local window = open("Quests")
				h.UI.questTab("week")
				h.UIShim.advance(0.1)
				for _, chip in window:GetDescendants() do
					if chip.Name == "Chip" and chip:FindFirstChild("Coin") then
						local coin = chip.Coin
						local left, top, right = drawn(chip.Amount)
						local coinRight = coin.AbsolutePosition.X + coin.AbsoluteSize.X
						local coinFoot = coin.AbsolutePosition.Y + coin.AbsoluteSize.Y
						if left < coinRight - 1 and top < coinFoot - 4 then
							error("MenuTidyWeek: the coin lies under the number")
						end
						if right > chip.AbsolutePosition.X + chip.AbsoluteSize.X + 1 then
							error("MenuTidyWeek: the number leaves its box")
						end
					end
				end
			end,
		},
		{
			"MenuTidyShards",
			function()
				on({ "christmasEvent", "eventGacha", "globeOpen" })
				local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
				local GlobeOpen =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GlobeOpen")
				local items = {}
				for index, id in { "Wreath", "SantaHat", "ElfHat", "StringLights", "KnitScarf" } do
					table.insert(items, {
						id = id,
						icon = "Bells" .. id,
						say = id,
						rarity = if id == "ElfHat" then "Epic" else "Rare",
						new = index % 2 == 1,
						shards = if index % 2 == 1 then 0 else 10,
					})
				end
				GlobeOpen.pose(GachaViewRules.results(items), "summary")
				local seen = 0
				for _, under in gui():GetDescendants() do
					if under.Name == "Under" and under:FindFirstChild("Shard") then
						seen += 1
						if under.Shard.AbsolutePosition.X < under.AbsolutePosition.X - 0.5 then
							error("MenuTidyShards: the shards hang off their tile")
						end
					end
				end
				if seen == 0 then
					error("MenuTidyShards: no tile with shards")
				end
			end,
		},
		{
			"MenuTidySupplies",
			function()
				on({ "gapTidy", "spaSupplies", "supplyRow", "supplyShop", "windowFit" })
				h.UI.setCoins(254613)
				h.UI.setSupplies(
					{ BubbleShampoo = 7, SpeedySoap = 2, SilkRibbon = 0, CatnipBomb = 0 },
					{ "BubbleShampoo" },
					{
						{ rarity = "Rare", percent = 53.8 },
						{ rarity = "Epic", percent = 31 },
						{ rarity = "Legendary", percent = 15.2 },
					},
					254613
				)
				local layer = open("Supplies")
				for _, item in { "BubbleShampoo", "SpeedySoap", "SilkRibbon" } do
					local row = layer:FindFirstChild(item, true)
					local _, top = drawn(row:FindFirstChild("Name") or row.Name)
					local does = row:FindFirstChild("Does")
					local foot = does.AbsolutePosition.Y + does.TextBounds.Y
					local middle = row.AbsolutePosition.Y + row.AbsoluteSize.Y / 2
					local off = math.abs((top + foot) / 2 - middle)
					if not phone() and off > row.AbsoluteSize.Y * 0.09 then
						error(
							`MenuTidySupplies: {item}'s words stand {math.floor(off)} px off its middle`
						)
					end
				end
			end,
		},
		{
			"MenuTidyProfile",
			function()
				on({ "profile" })
				local stats = {
					seconds = 987654,
					washes = 123456,
					coins = 98765432,
					bestStars = 5,
					legendary = 1234,
					pets = 456,
					builds = 78,
					friendWashes = 9999,
				}
				h.UI.setProfile({ name = "Longdisplaynamehere", all = stats, week = stats })
				local window = open("Profile")
				h.UIShim
					.require("StarterPlayer.StarterPlayerScripts.Client.UI.ProfileCard")
					.showTab("all")
				local tile = window:FindFirstChild("Tile_coins", true)
				if tile.Label.ZIndex <= tile.Number.ZIndex then
					error("MenuTidyProfile: the number is drawn over its label")
				end
				-- four tiles a row, the last one at the row's end: no hole at the right
				local grid, row = tile.Parent, 0
				local right = 0
				for _, each in grid:GetChildren() do
					if
						each:IsA("GuiObject")
						and each.AbsolutePosition.Y == tile.AbsolutePosition.Y
					then
						row += 1
						right = math.max(right, each.AbsolutePosition.X + each.AbsoluteSize.X)
					end
				end
				if row ~= 4 or right < grid.AbsolutePosition.X + grid.AbsoluteSize.X - 12 then
					error(`MenuTidyProfile: {row} tiles in a row, a hole at the right`)
				end
			end,
		},
		{
			"MenuTidyIndex",
			function()
				on({
					"catIndexWindow",
					"indexTabs",
					"indexOneList",
					"indexLegend",
					"legendPolish",
					"indexQuick",
					"indexMilestones",
					"indexNext",
					"indexClaimSeen",
					"indexSpecial",
					"specialVisitors",
					"moreCats",
					"claimAll",
					"claimAllMiddle",
					"claimAllTop",
					"indexNoGoals",
					"indexPlainBar",
				})
				local entries = h.indexMilestoneEntries(5)
				local rows = h.indexMilestoneRows(entries, {})
				for _, row in rows do
					row.claimed, row.reached = false, false
					row.have = math.min(row.have, row.need - 1)
				end
				h.UI.setIndex(entries, {}, 2)
				h.UI.setIndexMilestones(rows, {})
				open("CatIndex")
				h.UI.showIndexTab("Cats", "Special", nil)
				h.UIShim.advance(0.1)
				local say = gui():FindFirstChild("HeadSpecial", true):FindFirstChild("Next")
				local _, _, right = drawn(say)
				if right > say.AbsolutePosition.X + say.AbsoluteSize.X + 1 then
					error(`MenuTidyIndex: "{say.Text}" runs past its room`)
				end
			end,
		},
		{
			"MenuTidyMiss",
			function()
				on({
					"catHotel",
					"expansionDoor",
					"hotelExpeditions",
					"expeditionBoard",
					"expeditionDesk",
				})
				h.UI.setExpeditions({ open = true, wins = {}, crews = {}, now = os.time() }, 0, {
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Ghost", star = 1 },
				})
				local window = open("Expeditions")
				toBoard(window)
				h.UIShim.fire(
					h.UIShim.eventOf(window:FindFirstChild("Tripeasy", true), "Activated")
				)
				h.UIShim.advance(0.1)
				local miss = window:FindFirstChild("Miss", true)
				if miss.TextBounds.X > miss.AbsoluteSize.X then
					error(`MenuTidyMiss: "{miss.Text}" is cut`)
				end
			end,
		},
		{
			"MenuTidyPets",
			function()
				on({ "petsWindow", "roomFill" })
				h.UI.setPets({}, {})
				local window = open("Pets")
				local room = window:FindFirstChild("EmptyRoom", true)
				local pic = room and room:FindFirstChild("Pic", true)
				if not (pic and pic.Visible and pic.AbsoluteSize.Y >= 30) then
					error("MenuTidyPets: no picture in the empty Pets window")
				end
				local slots = window:FindFirstChild("Slots", true).List
				if
					room.AbsolutePosition.Y + room.AbsoluteSize.Y
					> slots.AbsolutePosition.Y + slots.AbsoluteSize.Y + 2
				then
					error("MenuTidyPets: the empty list is taller than the helpers' rows")
				end
			end,
		},
		{
			"MenuTidyTrips",
			function()
				on(DESK)
				h.UI.setExpeditions(away(), 0, crew())
				local window = open("Expeditions")
				toBoard(window)
				for _, key in { "easy", "medium", "hard", "extreme" } do
					local card = window:FindFirstChild("Trip" .. key, true)
					local foot = card.AbsolutePosition.Y + card.AbsoluteSize.Y
					for _, row in card.Column:GetChildren() do
						if
							row:IsA("GuiObject")
							and row.AbsolutePosition.Y + row.AbsoluteSize.Y > foot
						then
							error(`MenuTidyTrips: {key}'s {row.Name} hangs over the card's foot`)
						end
					end
				end
			end,
		},
		{
			"MenuTidyFull",
			function()
				on(DESK)
				-- the pick pets page with both crews out opens only without it
				game:GetService("ReplicatedStorage"):SetAttribute("LiveFlag_tripFull", false)
				h.UI.setExpeditions(away(), 0, crew())
				local window = open("Expeditions")
				toBoard(window)
				h.UIShim.fire(
					h.UIShim.eventOf(window:FindFirstChild("Tripmedium", true), "Activated")
				)
				h.UIShim.advance(0.1)
				local start = window:FindFirstChild("Start", true)
				local words = start:FindFirstChild("InkWords") or start
				if words.TextBounds.X > start.AbsoluteSize.X - 6 then
					error(`MenuTidyFull: "{words.Text}" runs over its button`)
				end
				-- the first row of pets shows its numbers whole, on the lowest phone too
				local share = window:FindFirstChild("Share", true)
				local list = share:FindFirstAncestor("Picker")
				local foot = list.AbsolutePosition.Y + list.AbsoluteSize.Y
				if share.AbsolutePosition.Y + share.AbsoluteSize.Y > foot then
					error(`MenuTidyFull: "{share.Text}" is cut by the list's foot`)
				end
			end,
		},
		{
			"MenuTidyTwoBoxes",
			function()
				on({ "petsWindow", "staffRename", "roomFill" })
				h.UI.setPets({
					{ id = 1, kind = "Clover", star = 1, slot = "player" },
					{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
				}, { Jo = true, Sam = true }, true)
				local window = open("Pets")
				for _, says in window:FindFirstChild("Slots", true):GetDescendants() do
					if
						says:IsA("TextLabel")
						and says.Name == "Says"
						and says.TextBounds.Y > says.AbsoluteSize.Y + 1
					then
						error(`MenuTidyTwoBoxes: "{says.Text}" is cut`)
					end
				end
			end,
		},
		{
			"MenuTidyNames",
			function()
				on({
					"catIndexWindow",
					"indexTabs",
					"indexOneList",
					"moreCats",
					"newCoats",
					"catVariants",
					"specialVisitors",
				})
				local CatRules = h.UIShim.require("ReplicatedStorage.Shared.CatRules")
				local entries = {}
				for _, names in CatRules.roster() do
					for _, name in names do
						entries[name] = { washed = true, resident = false }
					end
				end
				h.UI.setIndex(entries, {}, 2)
				open("CatIndex")
				local window = h.UI.windowFrame("IndexTabs")
				-- the row with the longest name in view, for the picture
				local card = window:FindFirstChild("Marshmallow", true)
				local list = card:FindFirstAncestorWhichIsA("ScrollingFrame")
				list.CanvasPosition =
					Vector2.new(0, card.AbsolutePosition.Y - list.AbsolutePosition.Y - 60)
				-- the kept lists of the other tabs are hidden and may hold an earlier scene's cards (issue 4985)
				local function shown(piece)
					while piece ~= window do
						if piece:IsA("GuiObject") and not piece.Visible then
							return false
						end
						piece = piece.Parent
					end
					return true
				end
				local read = 0
				for _, caption in window:GetDescendants() do
					if
						caption.Name == "Caption"
						and caption:IsA("TextLabel")
						and shown(caption)
					then
						read += 1
						if caption.TextBounds.X > caption.Parent.AbsoluteSize.X then
							error(`MenuTidyNames: "{caption.Text}" is wider than its card`)
						elseif string.find(caption.Text, "%l%u") then
							error(`MenuTidyNames: "{caption.Text}" has lost its space`)
						end
					end
				end
				if read < 100 then
					error(`MenuTidyNames: only {read} names were read`)
				end
			end,
		},
		{
			-- Roblox's largest text: the result card's "Send again" stays on its button
			"MenuTidyBigTrips",
			function()
				on(DESK)
				h.flag("textSizeFit", true)
				h.flag("expeditionPics", false)
				GuiService.PreferredTextSize = Enum.PreferredTextSize.Largest
				local view = away()
				view.crews = { ["2"] = view.crews["2"] }
				h.UI.setExpeditions(view, 0, crew())
				local window = open("Expeditions")
				h.UI.showExpeditionResult("easy", true, 150, "+3 Speedy Soap", "supply", { 4 })
				local button = window:FindFirstChild("SendAgain", true)
				local words = button:FindFirstChild("InkWords") or button
				if words.TextBounds.X * GROW > button.AbsoluteSize.X then
					error(`MenuTidyBigTrips: "{words.Text}" runs over its button`)
				end
			end,
		},
		{
			-- the window's X stands whole over the Reset save confirm
			"MenuTidyStartOver",
			function()
				on({
					"settingsCard",
					"settingsGrid",
					"settingsEdges",
					"resetAnyone",
					"windowRoom",
					"shortText",
				})
				local settings =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
				h.UI.setCanReset(true)
				local window = open("Settings")
				settings.showResetConfirm(true)
				h.UIShim.advance(0.3)
				local panel = window:FindFirstChild("ResetConfirm", true)
				if panel.Parent.Close.ZIndex <= panel.ZIndex then
					error("MenuTidyStartOver: the confirm covers the window's X", 0)
				end
			end,
		},
		{
			-- the title "Your pets" level with Fuse all beside it
			"MenuTidyFuseRow",
			function()
				on({
					"petsWindow",
					"petsTidy",
					"petSingles",
					"fuseShow",
					"fuseSoft",
					"fuseAll",
					"crateBeside",
				})
				h.UI.setPets({
					{ id = 1, kind = "Dragon", star = 1 },
					{ id = 2, kind = "Dragon", star = 1 },
					{ id = 3, kind = "Dragon", star = 1 },
				}, {}, false)
				local head = open("Pets"):FindFirstChild("FuseAll", true).Parent
				local function middle(piece)
					return piece.AbsolutePosition.Y + piece.AbsoluteSize.Y / 2
				end
				if
					head.Title.Visible
					and math.abs(middle(head.Title) - middle(head.FuseAll)) > 1.5
				then
					error(
						`MenuTidyFuseRow: the title's middle {middle(head.Title)} is not the button's {middle(
							head.FuseAll
						)}`,
						0
					)
				end
			end,
		},
		{
			-- Roblox's largest text: the Fuse button, under the pet's bonuses or in the card's corner (fuseCalm), is not
			-- on them
			"MenuTidyBigPets",
			function()
				on({
					"petsWindow",
					"petsTidy",
					"petSingles",
					"petBreakdown",
					"petOneLine",
					"petPerks",
					"bonusPics",
					"fuseShow",
					"fuseSoft",
					"petTileClear",
					"textSizeFit",
				})
				-- (issue 4673) the shim's own way, so the gate draws every word as Roblox does at that setting: with
				-- bigTextTrue a held word's TextSize is 1 and Roblox adds the rest
				h.UIShim.setTextSize("Largest")
				h.UI.setPets({
					{ id = 1, kind = "Dragon", star = 1 },
					{ id = 2, kind = "Dragon", star = 1 },
					{ id = 3, kind = "Dragon", star = 1 },
				}, {}, false)
				local fuse = open("Pets"):FindFirstChild("Fuse", true)
				for _, line in fuse.Parent:GetDescendants() do
					if
						line:IsA("TextLabel")
						and (line.Name == "Gives" or string.match(line.Name, "^Also%d$"))
						and line.AbsolutePosition.Y + line.AbsoluteSize.Y > fuse.AbsolutePosition.Y + 1
						and line.AbsolutePosition.Y < fuse.AbsolutePosition.Y + fuse.AbsoluteSize.Y - 1
					then
						error(`MenuTidyBigPets: Fuse covers "{line.Text}"`)
					end
				end
			end,
		},
	},
	close = function()
		h.UIShim.setTextSize(nil)
		h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GlobeOpen").clear()
		h.UIShim
			.require("StarterPlayer.StarterPlayerScripts.Client.UI.Settings")
			.showResetConfirm(false)
		h.UI.setCanReset(false)
		if opened then
			h.UI.close(opened)
			opened = nil
			workspace:SetAttribute("ChristmasOn", nil)
			h.UI.setAwards(nil)
		end
	end,
}
