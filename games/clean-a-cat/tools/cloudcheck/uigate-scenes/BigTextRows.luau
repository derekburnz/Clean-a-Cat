--!nocheck
-- BigTextRows (issue 4459, switch bigTextRows): rows with Roblox's bigger text sizes. Settings: a row's words stop
-- before its switch and "Normal" is whole. Crate: "+15% tips" is whole beside the chance. Who's next?: the New! tag
-- stands clear of the name. A Legendary pet card: "LEGENDARY!" stays on its card. Snow Globe: Odds stays clear of the
-- bells. Christmas Pass: the level's number stays under its word in the badge. A scene that only shows its fault on
-- the smallest phone sets the largest text itself, so the row takes its big text layout at every size.
local h = ...

local christmas = false -- the Christmas look is on for a scene here

local GuiService = game:GetService("GuiService")

local function gui()
	return game:GetService("Players").LocalPlayer.PlayerGui
end

local function on(keys)
	for _, key in { "textSizeFit", "bigTextMenus", "bigTextRows" } do
		h.flag(key, true)
	end
	for _, key in keys do
		h.flag(key, true)
	end
end

local function catPassState(points)
	return {
		season = 1,
		daysLeft = 23,
		points = points,
		level = points // 100,
		inLevel = points % 100,
		free = { ["1"] = true },
		paid = { ["1"] = true, ["2"] = true },
		owned = true,
		paidOn = true,
	}
end

local function right(piece)
	return piece.AbsolutePosition.X + piece.AbsoluteSize.X
end

return {
	close = function()
		if christmas then
			christmas = false
			workspace:SetAttribute("ChristmasOn", nil)
		end
	end,
	scenes = {
		{
			"BigRowsSettings",
			function()
				on({
					"settingsCard",
					"settingsGrid",
					"settingsRowCards",
					"rareShout",
					"hintsToggle",
				})
				local before = GuiService.PreferredTextSize
				GuiService.PreferredTextSize = Enum.PreferredTextSize.Largest
				h.UI.setVisitors(true)
				h.UI.open("Settings")
				h.UIShim.advance(0.6)
				local seen, fault = 0, nil
				for _, switch in gui():GetDescendants() do
					local row = switch.Parent
					local words = if switch.Name == "Switch" and row
						then row:FindFirstChild("Words")
						else nil
					if words and row.Visible then
						seen += 1
						local spare = switch.AbsolutePosition.X - right(words)
						if words.AutomaticSize ~= Enum.AutomaticSize.None or spare < 1 then
							fault = fault
								or `BigTextRows: {row.Name}'s words are not held clear of its switch ({spare} px)`
						end
					end
				end
				GuiService.PreferredTextSize = before
				if fault then
					error(fault, 0)
				elseif seen < 3 then
					error(`BigTextRows: {seen} switch rows in Settings`, 0)
				end
			end,
		},
		{
			"BigRowsCrate",
			function()
				on({ "crateWindow" })
				local CrateViewRules = h.UIShim.require("ReplicatedStorage.Shared.CrateViewRules")
				h.UI.showCrate(
					"normal",
					3,
					CrateViewRules.rows("normal", { Clover = true, Angler = true })
				)
				h.UIShim.advance(0.6)
				for _, boost in gui():GetDescendants() do
					if boost.Name == "Boost" and boost:IsA("TextLabel") then
						local wide, box = boost.TextBounds.X, boost.AbsoluteSize.X
						if string.find(boost.Text, "tips", 1, true) and boost.TextFits == false then
							error(`BigTextRows: "{boost.Text}" is {wide} px wide in {box}`, 0)
						end
					end
				end
			end,
		},
		{
			"BigRowsQueue",
			function()
				on({ "queueWindow" })
				local QueueViewRules = h.UIShim.require("ReplicatedStorage.Shared.QueueViewRules")
				local cards = QueueViewRules.cards(
					{ "Smudge", "Toffee", "LilacCloud" },
					h.indexEntries(),
					{}
				)
				h.UI.setQueue(cards, QueueViewRules.headline(cards, 2), {})
				h.UI.open("Queue")
				h.UIShim.advance(0.6)
				for _, new in gui():GetDescendants() do
					if new.Name == "New" and new.Parent and new.Parent.Name == "Pic" then
						local name = new.Parent.Parent:FindFirstChild("Name", true)
						local beside = name and name.AbsolutePosition.X >= right(new.Parent)
						if beside then
							local start = name.AbsolutePosition.X
							if name.TextXAlignment == Enum.TextXAlignment.Center then
								start += (name.AbsoluteSize.X - name.TextBounds.X) / 2
							end
							if right(new) > start then
								error(
									`BigTextRows: New! covers {right(new) - start} px of "{name.Text}"`,
									0
								)
							end
						end
					end
				end
			end,
		},
		{
			"BigRowsLegendary",
			function()
				h.hud(true)
				on({ "toastCards", "rewardPop", "petCard" })
				h.UI.setCoins(1240)
				h.UI.toast("You got Blaze! Legendary, +20% on your tips", "info")
				h.UIShim.advance(1)
				local word = nil
				for _, piece in gui():GetDescendants() do
					if piece.Name == "Rarity" and piece:IsA("TextLabel") then
						word = piece
					end
				end
				if word == nil then
					return -- without petReveal the card has no big rarity word
				end
				if word.TextBounds.X > word.AbsoluteSize.X then
					error(
						`BigTextRows: "{word.Text}" is {word.TextBounds.X} px wide in {word.AbsoluteSize.X}`,
						0
					)
				end
			end,
		},
		{
			"BigRowsGlobe",
			function()
				on({ "christmasEvent", "eventGacha", "eventClear" })
				local before = GuiService.PreferredTextSize
				GuiService.PreferredTextSize = Enum.PreferredTextSize.Largest
				h.UI.setWashStage(nil)
				local GachaViewRules = h.UIShim.require("ReplicatedStorage.Shared.GachaViewRules")
				h.UI.setGacha(true, {
					bells = "1,240",
					sure = GachaViewRules.sureText(7),
					shards = "45",
					rolls = GachaViewRules.rolls(500, nil),
					featured = GachaViewRules.featured({}, 45),
					results = {},
				})
				h.UI.open("SnowGlobe")
				h.UIShim.advance(0.6)
				local corner = nil
				for _, piece in gui():GetDescendants() do
					if piece.Name == "Corner" and piece:FindFirstChild("Have") then
						corner = piece
					end
				end
				local have = corner.Have
				local odds = corner.Parent.Chances.Odds
				local over = right(odds) - have.AbsolutePosition.X
				local size = odds:FindFirstChildWhichIsA("TextLabel", true).TextSize
				-- last: an open window draws again at the size it is put back to (issue 4673)
				GuiService.PreferredTextSize = before
				if over > 0 or size > 20 then
					error(
						`BigTextRows: Odds draws at {size} and reaches {over} px past the bells' left edge`,
						0
					)
				end
			end,
		},
		{
			"BigRowsPass",
			function()
				on({ "catPass", "catPassPaid", "christmasEvent" })
				local before = GuiService.PreferredTextSize
				GuiService.PreferredTextSize = Enum.PreferredTextSize.Largest
				christmas = true
				workspace:SetAttribute("ChristmasOn", true)
				h.UI.setCatPass(catPassState(1270), nil, true)
				h.UI.open("CatPass")
				h.UIShim.advance(0.6)
				local badge = gui():FindFirstChild("LevelBadge", true)
				local size = badge.Number.TextSize
				-- (issue 4673) back to the usual text size with the window open: the gate reads every word after it
				GuiService.PreferredTextSize = before
				h.UIShim.advance(0.2)
				if badge.Visible and size > 28 then
					error(`BigTextRows: the level's number draws at {size} over its word`, 0)
				end
			end,
		},
	},
}
