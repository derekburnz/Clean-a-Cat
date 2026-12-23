--!nocheck
-- FirstLoud (issue 3684, switch firstLoud): the first goal after the tutorial, "Wash 4 cats", with Suds' wash counted
-- as the first. The goal card's filled look (goalCardFill) must show it with its bar a quarter full and the count
-- "1 / 4", everything inside the card and the card on screen, at every gated size. The scene fails (a script error,
-- which the gate counts) when the bar is empty, not 25 to 30 percent full, or the count is not 1 / 4. With the switch
-- firstTwo (issue 4134) the goal is "Wash 2 cats": half full, "1 / 2" (scene FirstTwoGoal). Helpers are
-- GoalCardFill.luau's, so both scenes judge the card the same way.
local h = ...

local function gui()
	return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local function shownIn(piece, root)
	local up = piece
	while up and up ~= root do
		if up:IsA("GuiObject") and not up.Visible then
			return false
		end
		if up:IsA("ScreenGui") and not up.Enabled then
			return false
		end
		up = up.Parent
	end
	return true
end

local function tracker()
	return gui():FindFirstChild("QuestTracker", true)
end

local function piece(name)
	local root = tracker()
	if not root then
		return nil
	end
	-- the old card's rows keep pieces of the same names, hidden: the shown one counts
	for _, found in root:GetDescendants() do
		if found.Name == name and found:IsA("GuiObject") and shownIn(found, gui()) then
			return found
		end
	end
	return nil
end

local function switches(fill, auto)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"goalCardPanel",
			"questTracker",
			"guideQuest",
			"guideGo",
			"guideClaim",
			"goSmall",
			"goalPics",
			"gettingStarted",
			"goalTapAll",
			"hudDeclutter",
			"noDayDots",
			"goalPath",
		}
	do
		h.flag(name, true)
	end
	h.flag("goalCardFill", fill)
	h.flag("goalAutoClaim", auto)
	h.hud(true)
	h.UI.setCoins(1250)
end

-- The goal card's line for PATH's step `id` with `count` done; `ready` true while it waits to be paid.
local function line(id, count, ready)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	for index, step in GuideRules.PATH do
		if step.id == id then
			-- (firstLoud) the goal as the switch draws it: "Wash 4 cats"
			return GuideViewRules.line(
				GuideRules.PATH_BASE + index,
				count,
				false,
				ready,
				false,
				false,
				false,
				true
			)
		end
	end
	error("firstLoud: no goal " .. id)
end

local function inside(inner, outer, what, slack)
	slack = slack or 0.5
	local a0, a1 = inner.AbsolutePosition, inner.AbsolutePosition + inner.AbsoluteSize
	local b0, b1 = outer.AbsolutePosition, outer.AbsolutePosition + outer.AbsoluteSize
	if a0.X < b0.X - slack or a0.Y < b0.Y - slack or a1.X > b1.X + slack or a1.Y > b1.Y + slack then
		error(
			string.format(
				"firstLoud: %s (%.0f, %.0f to %.0f, %.0f) leaves %s (%.0f, %.0f to %.0f, %.0f)",
				what,
				a0.X,
				a0.Y,
				a1.X,
				a1.Y,
				outer.Name,
				b0.X,
				b0.Y,
				b1.X,
				b1.Y
			)
		)
	end
end

local function pinned(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_" .. name) == true
end

-- One goal in the filled look. `button` is the words its button must say, or nil for no button.
local function check(id, count, ready, auto, button, wantBar)
	local oldTall = nil
	if not pinned("goalCardFill") then
		switches(false, auto)
		h.UI.setGuide(line(id, count, ready))
		h.UIShim.advance(0.3)
		local old = piece("Card")
		oldTall = old and old.AbsoluteSize.Y
	end
	switches(true, auto)
	h.UI.setGuide(line(id, count, ready))
	h.UIShim.advance(0.3)
	local card = piece("Card")
	local fill = piece("GoalFill")
	if not card or not fill then
		error("firstLoud: the filled goal card does not show")
	end
	local view = workspace.CurrentCamera.ViewportSize
	local c0, c1 = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	if c0.X < 0 or c0.Y < 0 or c1.X > view.X + 0.5 or c1.Y > view.Y + 0.5 then
		error("firstLoud: the card leaves the screen")
	end
	for _, name in { "Tile", "Words", "Foot", "Header", "Reward" } do
		local part = piece(name)
		if not part or not part:IsDescendantOf(fill) then
			error("firstLoud: no " .. name)
		end
		inside(part, card, name)
	end
	local words, foot, tile = piece("Words"), piece("Foot"), piece("Tile")
	if words.AbsolutePosition.Y + words.TextBounds.Y > foot.AbsolutePosition.Y + 1 then
		error("firstLoud: the goal's words run into the foot")
	end
	if words.TextBounds.X > words.AbsoluteSize.X + 1 then
		error("firstLoud: the goal's words are wider than their room")
	end
	if tile.AbsoluteSize.X < 30 then
		error("firstLoud: the picture tile is under 30 px")
	end
	local reward = piece("Reward")
	local header = piece("Header")
	if header.AbsolutePosition.X + header.TextBounds.X > reward.AbsolutePosition.X - 2 then
		error("firstLoud: the header's words run into the reward")
	end
	-- the foot: the bar, the count and the button in a line, none over another
	local bar, countText, act = piece("Bar"), piece("Count"), piece("GoalButton")
	if wantBar and (not bar or bar.AbsoluteSize.X < 16) then
		error("firstLoud: no bar on this goal, so its foot stands empty")
	end
	local last = foot.AbsolutePosition.X
	for _, part in { bar, countText, act } do
		if part then
			inside(part, card, part.Name)
			if part.AbsolutePosition.X < last - 1 then
				error("firstLoud: " .. part.Name .. " lies over the piece before it")
			end
			local wide = if part:IsA("TextLabel") then part.TextBounds.X else part.AbsoluteSize.X
			last = part.AbsolutePosition.X + wide
		end
	end
	if button == nil then
		if act then
			error("firstLoud: a button shows on a goal the server pays by itself")
		end
		if not countText or not string.find(countText.Text, "Done!", 1, true) then
			error("firstLoud: a finished goal does not say Done!")
		end
	else
		if not act or act.Text ~= button then
			error("firstLoud: the button does not say " .. button)
		end
		if act.TextBounds.X > act.AbsoluteSize.X - 4 then
			error("firstLoud: the button's words do not fit it")
		end
	end
	if piece("GuideAct") then
		error("firstLoud: the old button row shows under the filled look")
	end
	-- no taller than the old card for the same goal by more than a line of its larger words (a finished goal's old
	-- card had no foot at all, so it is not compared)
	if oldTall and button == "Go" and card.AbsoluteSize.Y > oldTall + 24 then
		error(
			string.format(
				"firstLoud: the card is %.0f px tall, the old one was %.0f",
				card.AbsoluteSize.Y,
				oldTall
			)
		)
	end
end

-- The first goal's card with Suds' wash counted: the bar `low` to `high` full, the count and the words as given.
local function firstGoal(low, high, countWords, goalWords)
	local FirstLoudRules = h.UIShim.require("ReplicatedStorage.Shared.FirstLoudRules")
	local head = FirstLoudRules.headStart(0, FirstLoudRules.GOAL_ID, true, true)
	check(FirstLoudRules.GOAL_ID, head, nil, false, "Go", true)
	local bar = piece("Bar")
	local fill = bar and bar:FindFirstChild("Fill")
	if not fill then
		error("firstLoud: the first goal's bar does not show")
	end
	-- (barRound) the drawn width starts at the round end's circle; the share set is on the fill
	local set = fill:GetAttribute("RoundFillShare")
	local share = if type(set) == "number" then set else fill.Size.X.Scale
	if share < low - 0.001 or share > high + 0.001 then
		error(
			string.format(
				"firstLoud: the first goal's bar is %.0f%% full, not %.0f to %.0f",
				share * 100,
				low * 100,
				high * 100
			)
		)
	end
	local count = piece("Count")
	if not count or count.Text ~= countWords then
		error("firstLoud: the count does not say " .. countWords)
	end
	local words = piece("Words")
	if not words or words.Text ~= goalWords then
		error("firstLoud: the goal does not say " .. goalWords)
	end
end

return {
	scenes = {
		{
			"FirstLoudGoal",
			function()
				h.flag("firstLoud", true)
				-- (firstTwo, issue 4134) in dev's switch state firstTwo is pinned on and the goal is two cats: the scene
				-- below judges that card, so this one judges it the same way there
				if pinned("firstTwo") then
					firstGoal(0.5, 0.5, "1 / 2", "Wash 2 cats")
				else
					firstGoal(0.25, 0.3, "1 / 4", "Wash 4 cats")
				end
			end,
		},
		{
			-- (issue 4134, switch firstTwo) "Wash 2 cats" with Suds' wash counted: the bar half full, "1 / 2"
			"FirstTwoGoal",
			function()
				h.flag("firstLoud", true)
				h.flag("firstTwo", true)
				firstGoal(0.5, 0.5, "1 / 2", "Wash 2 cats")
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
