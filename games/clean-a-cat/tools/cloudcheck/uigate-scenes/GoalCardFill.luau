--!nocheck
-- GoalCardFill (issue 3335, switch goalCardFill) and the paid goal's coin flight (issue 3334, switch goalAutoClaim).
-- The Next goal card's filled look with the shortest goal, the longest, a counted one and a finished one. Each scene
-- fails (a script error, which the gate counts) when the filled look does not show, when a piece of it leaves the
-- card or the card leaves the screen, when the words run into the foot, when a goal done in one go has no bar (the
-- empty corner Derek saw), when a Claim button shows on a goal the server pays by itself, or when the card is taller
-- than the old one was for the same goal. The flight scene fails when no coin flies for a paid goal, when one flies
-- at a join or for a count going up, or when a coin is still on screen after the flight.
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
			return GuideViewRules.line(GuideRules.PATH_BASE + index, count, false, ready)
		end
	end
	error("goalCardFill: no goal " .. id)
end

local function inside(inner, outer, what, slack)
	slack = slack or 0.5
	local a0, a1 = inner.AbsolutePosition, inner.AbsolutePosition + inner.AbsoluteSize
	local b0, b1 = outer.AbsolutePosition, outer.AbsolutePosition + outer.AbsoluteSize
	if a0.X < b0.X - slack or a0.Y < b0.Y - slack or a1.X > b1.X + slack or a1.Y > b1.Y + slack then
		error(
			string.format(
				"goalCardFill: %s (%.0f, %.0f to %.0f, %.0f) leaves %s (%.0f, %.0f to %.0f, %.0f)",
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
		error("goalCardFill: the filled goal card does not show")
	end
	local view = workspace.CurrentCamera.ViewportSize
	local c0, c1 = card.AbsolutePosition, card.AbsolutePosition + card.AbsoluteSize
	if c0.X < 0 or c0.Y < 0 or c1.X > view.X + 0.5 or c1.Y > view.Y + 0.5 then
		error("goalCardFill: the card leaves the screen")
	end
	for _, name in { "Tile", "Words", "Foot", "Header", "Reward" } do
		local part = piece(name)
		if not part or not part:IsDescendantOf(fill) then
			error("goalCardFill: no " .. name)
		end
		inside(part, card, name)
	end
	local words, foot, tile = piece("Words"), piece("Foot"), piece("Tile")
	if words.AbsolutePosition.Y + words.TextBounds.Y > foot.AbsolutePosition.Y + 1 then
		error("goalCardFill: the goal's words run into the foot")
	end
	if words.TextBounds.X > words.AbsoluteSize.X + 1 then
		error("goalCardFill: the goal's words are wider than their room")
	end
	if tile.AbsoluteSize.X < 30 then
		error("goalCardFill: the picture tile is under 30 px")
	end
	local reward = piece("Reward")
	local header = piece("Header")
	if header.AbsolutePosition.X + header.TextBounds.X > reward.AbsolutePosition.X - 2 then
		error("goalCardFill: the header's words run into the reward")
	end
	-- the foot: the bar, the count and the button in a line, none over another
	local bar, countText, act = piece("Bar"), piece("Count"), piece("GoalButton")
	if wantBar and (not bar or bar.AbsoluteSize.X < 16) then
		error("goalCardFill: no bar on this goal, so its foot stands empty")
	end
	local last = foot.AbsolutePosition.X
	for _, part in { bar, countText, act } do
		if part then
			inside(part, card, part.Name)
			if part.AbsolutePosition.X < last - 1 then
				error("goalCardFill: " .. part.Name .. " lies over the piece before it")
			end
			local wide = if part:IsA("TextLabel") then part.TextBounds.X else part.AbsoluteSize.X
			last = part.AbsolutePosition.X + wide
		end
	end
	if button == nil then
		if act then
			error("goalCardFill: a button shows on a goal the server pays by itself")
		end
		if not countText or not string.find(countText.Text, "Done!", 1, true) then
			error("goalCardFill: a finished goal does not say Done!")
		end
	else
		if not act or act.Text ~= button then
			error("goalCardFill: the button does not say " .. button)
		end
		if act.TextBounds.X > act.AbsoluteSize.X - 4 then
			error("goalCardFill: the button's words do not fit it")
		end
	end
	if piece("GuideAct") then
		error("goalCardFill: the old button row shows under the filled look")
	end
	-- no taller than the old card for the same goal by more than a line of its larger words (a finished goal's old
	-- card had no foot at all, so it is not compared)
	if oldTall and button == "Go" and card.AbsoluteSize.Y > oldTall + 24 then
		error(
			string.format(
				"goalCardFill: the card is %.0f px tall, the old one was %.0f",
				card.AbsoluteSize.Y,
				oldTall
			)
		)
	end
end

local function flying()
	return h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CoinFly").flying()
end

return {
	scenes = {
		{
			"GoalCardFillShort",
			function()
				check("hireJo", 0, nil, false, "Go", true)
			end,
		},
		{
			"GoalCardFillLong",
			function()
				check("special1", 0, nil, false, "Go", true)
			end,
		},
		{
			"GoalCardFillCount",
			function()
				-- (shampooGoal, issue 4167) with that switch on, as in dev's state where it cannot be turned off,
				-- "Use Bubble Shampoo on a cat" (1 of 1) stands in wash5's place. The counted goal is then "Wash 20
				-- cats", and the bar and the count are checked against each other, whatever the goal's size.
				local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
				local ShampooGoalRules =
					h.UIShim.require("ReplicatedStorage.Shared.ShampooGoalRules")
				if ShampooGoalRules.on(LiveFlags.isOn) then
					check("wash20", 8, nil, false, "Go", false)
				else
					check("wash5", 2, nil, false, "Go", false)
				end
				local bar = piece("Bar")
				local fill = bar and bar:FindFirstChild("Fill")
				-- (barRound) the drawn width starts at the round end's circle; the share set is on the fill
				local share = fill and fill:GetAttribute("RoundFillShare")
				local done = if type(share) == "number"
					then share
					elseif fill then fill.Size.X.Scale
					else 0
				local count = piece("Count")
				local have, of = string.match(if count then count.Text else "", "^(%d+) / (%d+)$")
				local a, b = tonumber(have), tonumber(of)
				if a == nil or b == nil or a < 1 or b <= a then
					error(
						"goalCardFill: the count is not a part done of a counted goal: "
							.. tostring(count and count.Text)
					)
				end
				if bar and math.abs(done - a / b) > 0.01 then
					error(
						string.format(
							"goalCardFill: %d of %d does not fill the bar to %d%% (it is at %d%%)",
							a,
							b,
							math.floor(100 * a / b + 0.5),
							math.floor(100 * done + 0.5)
						)
					)
				end
			end,
		},
		{
			"GoalCardFillClaim",
			function()
				-- guideClaim without goalAutoClaim: a green Claim pill in the foot, not a full width button
				-- (dev's state pins goalAutoClaim on: there the goal pays by itself and shows no Claim)
				-- (questTapClaim, issue 4297) pinned on too, it brings the Claim back
				-- (mainQuestPays, issue 4575) and with that pinned too, it pays by itself again
				if
					pinned("mainQuestPays")
					or pinned("goalAutoClaim") and not pinned("questTapClaim")
				then
					check("wash5", 5, true, true, nil, false)
				else
					check("wash5", 5, true, false, "Claim", false)
				end
			end,
		},
		{
			"GoalCardFillDone",
			function()
				-- goalAutoClaim: the server pays by itself, so no button; the bar is full and the count says Done!
				-- (questTapClaim pinned on in dev's state: the goal waits for a tap, see QuestTapClaim.luau)
				local button = if pinned("questTapClaim") and not pinned("mainQuestPays")
					then "Claim"
					else nil
				check("wash5", 5, true, true, button, false)
			end,
		},
		{
			"GoalAutoFly",
			function()
				switches(true, true)
				local CoinFly =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.CoinFly")
				-- a join: the first line, even a finished one, flies nothing
				h.UI.setGuide(nil)
				h.UI.setGuide(line("wash5", 5, true))
				if CoinFly.flying() ~= 0 then
					error("goalAutoFly: coins fly at a join")
				end
				-- the server paid it and the card moved on: coins fly
				h.UI.setGuide(line("hireJo", 0, nil))
				h.UI.payQuest() -- (mainQuestNow, issue 4722) in dev's state MainQuestPayController lets them go
				local Comfort =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.Comfort")
				local still = Comfort.reducedMotion() or Comfort.lessSparkle()
				if not still and CoinFly.flying() < 3 then
					error("goalAutoFly: no coins fly for a paid goal")
				end
				h.UIShim.advance(0.25) -- the picture: coins on their way
				-- a count going up flies nothing more
				local before = CoinFly.flying()
				h.UI.setGuide(line("hireJo", 0, nil))
				if CoinFly.flying() ~= before then
					error("goalAutoFly: coins fly for a goal that was not paid")
				end
			end,
		},
		{
			"GoalAutoFlyOver",
			function()
				switches(true, true)
				h.UI.setGuide(line("wash5", 5, true))
				h.UI.setGuide(line("hireJo", 0, nil))
				h.UI.payQuest()
				h.UIShim.advance(2)
				if flying() ~= 0 or gui():FindFirstChild("CoinFly", true) then
					error("goalAutoFly: a coin is still on screen after the flight")
				end
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
