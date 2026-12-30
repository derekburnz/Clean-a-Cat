--!nocheck
-- GoalTouch (issue 3877, switch goalTouch): on a phone or tablet the goal card took the touch meant for the tap button
-- under it, so Go did nothing. The shim has no fingers, so this asks which piece of the card a touch reaches first
-- (the topmost one with Active on, as Roblox gives it out) at the Go pill, on the goal's words and on its picture. It
-- fails when that is not the tap button, when its press is not the goal's "go", or when a card with no goal lets a
-- touch through to the world. The "off" scene draws the card as it was. A real finger is still a Studio check.
local h = ...

local presses = {}
local listening = false

local function tracker()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("QuestTracker", true)
end

local function has(piece, x, y)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return x >= at.X and x <= at.X + size.X and y >= at.Y and y <= at.Y + size.Y
end

-- the piece under `root` a touch at (x, y) reaches first: siblings by ZIndex, then by their order; children over parents
local function taker(root, x, y)
	local kids = {}
	for index, kid in root:GetChildren() do
		if kid:IsA("GuiObject") and kid.Visible then
			table.insert(kids, { gui = kid, index = index })
		end
	end
	table.sort(kids, function(a, b)
		if a.gui.ZIndex ~= b.gui.ZIndex then
			return a.gui.ZIndex > b.gui.ZIndex
		end
		return a.index > b.index
	end)
	for _, kid in kids do
		local found = taker(kid.gui, x, y)
		if found then
			return found
		end
		if kid.gui.Active and has(kid.gui, x, y) then
			return kid.gui
		end
	end
	return nil
end

local function shown(root, name)
	for _, piece in root:GetDescendants() do
		if piece.Name == name and piece:IsA("GuiObject") then
			local up = piece
			while up ~= root and up.Visible do
				up = up.Parent
			end
			if up == root then
				return piece
			end
		end
	end
	return nil
end

local function takes(root, piece)
	local at, size = piece.AbsolutePosition, piece.AbsoluteSize
	return taker(root, at.X + size.X / 2, at.Y + size.Y / 2)
end

local function show(on, filled, place)
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"hudPolish",
			"goalCardPanel",
			"questTracker",
			"guideQuest",
			"guideGo",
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
	h.flag("goalTouch", on)
	h.hud(true)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + place, 0, false, nil))
	h.UIShim.advance(0.1)
end

local function check(names)
	local root = tracker()
	if not root or not root.Visible then
		error("goalTouch: no goal card")
	end
	if not listening then
		listening = true
		h.UI.onGuidePress(function(kind)
			table.insert(presses, kind)
		end)
	end
	for _, name in names do
		local piece = shown(root, name)
		if not piece then
			error("goalTouch: the card shows no " .. name)
		end
		local got = takes(root, piece)
		if not got or got.Name ~= "StartedTap" then
			error(
				`goalTouch: a touch on {name} goes to {if got then got.Name else "the world"}, not the tap button`
			)
		end
		table.clear(presses)
		h.UIShim.fire(h.UIShim.eventOf(got, "Activated"))
		h.UIShim.advance(0.05)
		if #presses ~= 1 or presses[1] ~= "go" then
			error(`goalTouch: a tap on {name} pressed "{table.concat(presses, ", ")}", not one go`)
		end
	end
end

return {
	scenes = {
		{
			"GoalTouchOff",
			function()
				show(false, true, 2)
			end,
		},
		{
			"GoalTouch",
			function()
				show(true, true, 2)
				check({ "GoalButton", "Words", "Tile" })
			end,
		},
		{
			"GoalTouchOldCard",
			function()
				show(true, false, 2)
				-- (dev state pins goalCardFill on: then it is the filled card again)
				local filled = shown(tracker(), "GoalFill") ~= nil
				check(if filled then { "GoalButton", "Words" } else { "GuideAct", "Words" })
			end,
		},
		{
			"GoalTouchNoGoal",
			function()
				show(true, true, 2)
				h.UI.setGuide(nil)
				h.UIShim.advance(0.1)
				local root = tracker()
				if root.Visible and not takes(root, root) then
					error("goalTouch: a touch on a card with no goal reaches the world")
				end
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
