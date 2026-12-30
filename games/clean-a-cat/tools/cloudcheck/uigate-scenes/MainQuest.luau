--!nocheck
-- MainQuest (issue 4175, switch mainQuest): the guide's goals are called "Main Quest" on the goal card and on the
-- stuck pointer's card. "Main Quest 26 / 26" is six letters longer than "Goal 26 / 26", and the card's heading shares
-- its line with the coin chip, so the card picks a shorter form where the long one does not fit ("Main Quest 26/26",
-- then "Main Quest 26"). Each card scene walks every goal on the path and fails when the heading does not say Main
-- Quest, still says goal, runs into the reward at this size, or changes form along the list. The picture is the
-- last goal. The Off scene draws the old words.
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

-- the shown piece of this name under the layer `layerName` (the old card keeps hidden pieces of the same names)
local function piece(layerName, name)
	local root = gui():FindFirstChild(layerName, true)
	if not root then
		return nil
	end
	for _, found in root:GetDescendants() do
		if found.Name == name and found:IsA("GuiObject") and shownIn(found, gui()) then
			return found
		end
	end
	return nil
end

local function pinned(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_" .. name) == true
end

local function switches(filled, on)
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
	h.flag("goalCardFill", filled)
	h.flag("mainQuest", on)
	h.hud(true)
	h.UI.setCoins(1250)
end

-- The heading of the card as drawn: the filled look's "Header", else the old card's "Title".
local function heading()
	return piece("QuestTracker", "Header") or piece("QuestTracker", "Title")
end

local function checkHeading(want, what)
	local head = heading()
	local reward = piece("QuestTracker", "Reward")
	if not head or not reward then
		error("mainQuest: no heading or reward on the goal card for " .. what)
	end
	if string.sub(head.Text, 1, #want) ~= want then
		error(
			string.format("mainQuest: the heading says %q, not %s, for %s", head.Text, want, what)
		)
	end
	if want == "Main Quest" and string.find(string.lower(head.Text), "goal", 1, true) then
		error(string.format("mainQuest: the heading %q still says goal", head.Text))
	end
	if head.AbsolutePosition.X + head.TextBounds.X > reward.AbsolutePosition.X - 2 then
		error(
			string.format(
				"mainQuest: the heading %q (ends x %.0f) runs into the reward (starts x %.0f) for %s",
				head.Text,
				head.AbsolutePosition.X + head.TextBounds.X,
				reward.AbsolutePosition.X,
				what
			)
		)
	end
	local card = piece("QuestTracker", "Card")
	local view = workspace.CurrentCamera.ViewportSize
	if card and card.AbsolutePosition.X + card.AbsoluteSize.X > view.X + 0.5 then
		error("mainQuest: the card leaves the screen for " .. what)
	end
end

-- Every goal on the path in turn, the last one left drawn.
local function walk(filled)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	local seen, form = 0, nil
	for index, step in GuideRules.PATH do
		local line = GuideViewRules.line(GuideRules.PATH_BASE + index, 0, false, nil)
		if line then
			h.UI.setGuide(line)
			h.UIShim.advance(0.1)
			checkHeading("Main Quest", step.id)
			-- one form for the whole list: "Main Quest # / #" must not turn into "Main Quest #/#" at goal 10
			local now = string.gsub(heading().Text, "%d+", "#")
			if form and now ~= form then
				error(
					string.format(
						"mainQuest: the heading changes form at %s: %s then %s",
						step.id,
						form,
						now
					)
				)
			end
			form = now
			seen += 1
		end
	end
	if seen == 0 then
		error("mainQuest: no goal on the path drew")
	end
end

return {
	scenes = {
		{
			"MainQuestOff",
			function()
				if pinned("mainQuest") then
					switches(true, true) -- dev's state pins it on: the same picture as the card scene
					h.UI.setGuide(nil)
					return
				end
				switches(true, false)
				local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
				local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
				h.UI.setGuide(
					GuideViewRules.line(GuideRules.PATH_BASE + #GuideRules.PATH, 0, false, nil)
				)
				h.UIShim.advance(0.1)
				checkHeading("Goal", "the switch off")
			end,
		},
		{
			"MainQuestCard",
			function()
				switches(true, true)
				walk(true)
			end,
		},
		{
			"MainQuestOldCard",
			function()
				-- the one-line card (goalCardFill off; dev's state pins it on, and then this is the filled card again)
				switches(false, true)
				walk(false)
			end,
		},
		{
			"MainQuestStuck",
			function()
				h.flag("stuckPointer", true)
				h.flag("mainQuest", true)
				h.hud(true)
				local StuckPointer =
					h.UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.StuckPointer")
				local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
				local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
				StuckPointer.build(gui(), function() end)
				local line = GuideViewRules.line(GuideRules.PATH_BASE + 1, 0, false, nil)
				StuckPointer.show(nil, {
					text = line.text,
					picture = GuideViewRules.pictureOf(line, function()
						return true
					end),
				})
				h.UIShim.advance(0.1)
				local title = piece("StuckPointer", "Title")
				if not title then
					error("mainQuest: no title on the stuck pointer's card")
				end
				if title.Text ~= "Main Quest" then
					error(string.format("mainQuest: the stuck pointer's card says %q", title.Text))
				end
				if title.TextBounds.X > title.AbsoluteSize.X + 1 then
					error("mainQuest: the stuck pointer's title is wider than its room")
				end
				StuckPointer.hide()
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
