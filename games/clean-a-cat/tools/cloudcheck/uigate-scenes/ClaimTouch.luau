--!nocheck
-- ClaimTouch (issue 4387): turning off one of the goal card's own switches (goalTouch, goalTapAll, goalCardFill) while
-- questTapClaim stays on must never leave a Claim nobody can press. Each scene draws a finished Main Quest with one of them off and fails
-- when the card shows a Claim but a touch on it reaches no button (the topmost piece with Active on takes a touch, as
-- in GoalTouch.luau). No Claim at all is right: the server then pays the quest by itself (GoalAutoRules). The dev
-- sizes pin these switches on, so there the scenes draw the usual Claim and check that it takes a touch.
local h = ...

local NAMES = {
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
	"goalTouch",
	"goalSnug",
	"hudDeclutter",
	"noDayDots",
	"goalPath",
	"goalCardFill",
	"goalAutoClaim",
	"questTapClaim",
}

local function tracker()
	local gui = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
	return gui:FindFirstChild("QuestTracker", true)
end

-- the shown piece called `name`, or nil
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

-- the piece under `root` a touch at (x, y) reaches first: siblings by ZIndex, then by their order; children first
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
		local at, size = kid.gui.AbsolutePosition, kid.gui.AbsoluteSize
		if
			kid.gui.Active
			and kid.gui.Interactable -- the filled card's own pill takes no press (UI/HUD/GoalCard)
			and x >= at.X
			and x <= at.X + size.X
			and y >= at.Y
			and y <= at.Y + size.Y
		then
			return kid.gui
		end
	end
	return nil
end

-- a finished "Wash 20 cats" (past the Getting Started goals) with the switch `off` turned off
local function check(off)
	h.allButtons(true)
	for _, name in NAMES do
		h.flag(name, name ~= off)
	end
	h.hud(true)
	h.UI.setCoins(1250)
	h.UI.setGuide(nil)
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
	for index, step in GuideRules.PATH do
		if step.id == "wash20" then
			h.UI.setGuide(GuideViewRules.line(GuideRules.PATH_BASE + index, 20, false, true))
		end
	end
	h.UIShim.advance(1)
	local root = tracker()
	if not root or not root.Visible then
		error("claimTouch: no goal card")
	end
	for _, name in { "GoalButton", "GuideAct" } do
		local button = shown(root, name)
		if button and button.Text == "Claim" then
			local at, size = button.AbsolutePosition, button.AbsoluteSize
			local got = taker(root, at.X + size.X / 2, at.Y + size.Y / 2)
			if not got or not got:IsA("GuiButton") then
				error(
					`claimTouch: with {off} off the Claim takes no touch ({if got
						then got.Name
						else "the world"} gets it), so the quest never pays`
				)
			end
		end
	end
end

return {
	scenes = {
		{
			"ClaimTouchOff",
			function()
				check("goalTouch")
			end,
		},
		{
			"ClaimTapAllOff",
			function()
				check("goalTapAll")
			end,
		},
		{
			"ClaimFillOff",
			function()
				check("goalCardFill")
			end,
		},
	},
	close = function()
		h.UI.setGuide(nil)
	end,
}
