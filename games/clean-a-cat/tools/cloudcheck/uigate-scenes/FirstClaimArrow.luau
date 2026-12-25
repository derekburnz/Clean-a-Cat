--!nocheck
-- FirstClaimArrow (issue 4475, switch firstClaimArrow): the yellow arrow on the goal card's Claim while a new player's
-- first quest waits for its tap. Each scene fails (a script error, which the gate counts) on a miss.
--   FirstClaimArrow       the arrow points at the card whose tap claims (its pill says Claim), shows, stays on the screen and lies on no button and no
--                         words of the HUD
--   FirstClaimArrowQuiet  no arrow on a later goal, with the goal not done, with a cat in the arms, with a window or
--                         the recap open (it comes once that closes), with Hints off, under another caller's arrow (left alone), switch off
--   FirstClaimArrowGone   the tap on the card ends it in the same frame and it stays gone on the next goal
local h = ...

-- (arrowGate, issue 4607) an arrow is shown with its two answers; here the task is always there to do
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Point = h.UIShim.require(CLIENT .. "Controllers.ClaimPointController")
local Hints = h.UIShim.require(CLIENT .. "UI.Hints")
local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
local CarryRules = h.UIShim.require("ReplicatedStorage.Shared.CarryRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local player = game:GetService("Players").LocalPlayer

local FIRST = GuideRules.VARIETY_BASE + 1

-- outside dev's switch state: the goal card's own switches and the arrow's, as live has them
local CHAIN = {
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
	"hintsToggle",
	"arrowClear",
	"arrowHold",
}

local function goal(at, done)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
	local step = GuideRules.stepNow(at, LiveFlags.isOn)
	h.UI.setGuide(GuideViewRules.line(at, if done then step.goal else 0, false, done))
end

local function look()
	Point.check()
	h.UIShim.advance(0.6) -- the arrow reads the screen and takes its place
end

local function open(at, done)
	h.allButtons(true)
	for _, name in CHAIN do
		h.flag(name, true)
	end
	h.flag("firstClaimArrow", true)
	h.flag("mainQuestPays", false)
	h.hud(true)
	h.UI.closeAll()
	h.UI.setCoins(120)
	Hints.set(true)
	player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
	GuideArrow.point(nil)
	Point.wire()
	h.UI.setGuide(nil)
	goal(at, done)
	h.UIShim.advance(1)
	look()
end

local function layer()
	return player.PlayerGui:FindFirstChild("CleanACat_GuideArrow")
end

local function arrow()
	local top = layer()
	local holder = top and top:FindFirstChild("Arrow")
	return if top and top.Enabled and holder and holder.Visible then holder else nil
end

local function none(what)
	if GuideArrow.pointed() ~= nil or arrow() ~= nil then
		error(`firstClaimArrow: {what}: the arrow shows`, 0)
	end
end

local function shown(piece)
	local up = piece
	while up and up ~= player.PlayerGui do
		if (up:IsA("GuiObject") and not up.Visible) or (up:IsA("ScreenGui") and not up.Enabled) then
			return false
		end
		up = up.Parent
	end
	return true
end

local function claim()
	local button = h.UI.claimButton()
	local root = player.PlayerGui:FindFirstChild("QuestTracker", true)
	local pill = root and root:FindFirstChild("GoalButton", true)
	if button == nil or pill == nil or pill.Text ~= GuideViewRules.CLAIM or not shown(pill) then
		error("firstClaimArrow: the first quest is done and its card shows no Claim", 0)
	end
	if GuideArrow.pointed() ~= button then
		error("firstClaimArrow: no arrow on the Claim", 0)
	end
	return button
end

-- (mainQuestPays, issue 4575) A size in dev's switch state may pin that switch on: the quest then pays by itself,
-- so there is no Claim and no arrow. True when that is so (and checked).
local function paysItself()
	open(FIRST, true)
	if not LiveFlags.isOn("mainQuestPays") then
		return false
	end
	none("the quest pays by itself")
	return true
end

return {
	scenes = {
		{
			"FirstClaimArrow",
			function()
				if paysItself() then
					return
				end
				open(FIRST, true)
				local button = claim()
				local holder = arrow()
				if holder == nil then
					error("firstClaimArrow: the arrow found no clear place by the Claim", 0)
				end
				local a1 = holder.AbsolutePosition
				local a2 = a1 + holder.AbsoluteSize
				local full = layer():FindFirstChild("Full")
				local s1 = full.AbsolutePosition
				local s2 = s1 + full.AbsoluteSize
				if
					a1.X < s1.X - 0.5
					or a1.Y < s1.Y - 0.5
					or a2.X > s2.X + 0.5
					or a2.Y > s2.Y + 0.5
				then
					error("firstClaimArrow: the arrow runs off the screen", 0)
				end
				for _, name in { "HUD", "TopPills" } do
					local hud = player.PlayerGui:FindFirstChild(name)
					for _, piece in if hud then hud:GetDescendants() else {} do
						local words = piece:IsA("TextLabel") and piece.Text ~= ""
						if
							(words or piece:IsA("GuiButton"))
							and piece ~= button
							and shown(piece)
						then
							local p1 = piece.AbsolutePosition
							local p2 = p1 + piece.AbsoluteSize
							if
								math.min(a2.X, p2.X) - math.max(a1.X, p1.X) > 1
								and math.min(a2.Y, p2.Y) - math.max(a1.Y, p1.Y) > 1
							then
								error(`firstClaimArrow: the arrow lies on {piece:GetFullName()}`, 0)
							end
						end
					end
				end
			end,
		},
		{
			"FirstClaimArrowQuiet",
			function()
				if paysItself() then
					return
				end
				open(FIRST + 1, true)
				none("a later goal")
				open(FIRST, false)
				none("the goal not done")
				open(FIRST, true)
				claim()
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				look()
				none("a cat in the arms")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
				look()
				claim()
				h.UI.open("Shop")
				look()
				none("a window open")
				open(FIRST, true)
				h.UI.showRecap({
					cat = "Cotton",
					rarity = "Common",
					coins = 8,
					tip = 2,
					bonus = 0,
					stars = 2,
					score = 2,
					isNew = false,
					full = true,
					arrived = 1,
				})
				h.UIShim.advance(1.5)
				if not h.UI.recapOpen() then
					error("firstClaimArrow: the scene's recap did not open", 0)
				end
				look()
				none("the recap open")
				h.UIShim.require(CLIENT .. "UI.Recap").close()
				h.UIShim.advance(1)
				look()
				claim() -- the moment it is for: the recap just went
				open(FIRST, true)
				Hints.set(false)
				look()
				none("Hints off")
				open(FIRST, true)
				claim()
				local other = h.UI.sideButton("Shop")
				GuideArrow.point(other, "goal", TO_DO)
				Point.check()
				if GuideArrow.pointed() ~= other then
					error("firstClaimArrow: it took or cleared another caller's arrow", 0)
				end
				GuideArrow.point(nil)
				open(FIRST, true)
				h.flag("firstClaimArrow", false)
				look()
				-- a size in dev's switch state may pin the switch
				if not LiveFlags.isOn("firstClaimArrow") then
					none("the switch off")
				end
			end,
		},
		{
			"FirstClaimArrowGone",
			function()
				if paysItself() then
					return
				end
				open(FIRST, true)
				local button = claim()
				h.UIShim.fire(h.UIShim.eventOf(button, "Activated"))
				none("the frame of the tap")
				goal(FIRST + 1, false)
				h.UIShim.advance(0.6)
				look()
				none("the next goal")
			end,
		},
	},
	close = function()
		GuideArrow.point(nil)
		Hints.set(true)
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(CarryRules.ATTRIBUTE, nil)
		h.UI.setGuide(nil)
		Point.check()
	end,
}
