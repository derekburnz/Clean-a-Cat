--!nocheck
-- MainQuestPays (issue 4575, switch mainQuestPays): a finished Main Quest pays by itself. Each scene fails (a script
-- error, which the gate counts) on a miss.
--   MainQuestPaysDone   the done quest's card shows Done! with no Claim, a tap on it does nothing, and nothing is asked
--                       for while the recap or a window is up
--   MainQuestPaysNext   in plain view the claim is asked for once, the coins fly and the next quest shows; that one is
--                       paid the same way when it is done
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Pay = h.UIShim.require(CLIENT .. "Controllers.MainQuestPayController")
local Comfort = h.UIShim.require(CLIENT .. "UI.Comfort")
local CoinFly = h.UIShim.require(CLIENT .. "UI.CoinFly")
local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")
local player = game:GetService("Players").LocalPlayer

local FIRST = GuideRules.VARIETY_BASE + 1
local asked = {}
local wired = false

local function goal(at, done)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, if done then true else nil)
	local step = GuideRules.stepNow(at, LiveFlags.isOn)
	h.UI.setGuide(GuideViewRules.line(at, if done then step.goal else 0, false, done))
end

-- the piece `name` of the card that is really on screen: the card keeps its older, hidden look under the same names
local function piece(name)
	local root = player.PlayerGui:FindFirstChild("QuestTracker", true)
	for _, found in if root then root:GetDescendants() else {} do
		if found.Name == name and found:IsA("GuiObject") then
			local up, seen = found, true
			while up and up ~= player.PlayerGui do
				if up:IsA("GuiObject") and not up.Visible then
					seen = false
				end
				up = up.Parent
			end
			if seen then
				return found
			end
		end
	end
	return nil
end

-- the controller's loop for `seconds`
local function run(seconds)
	for _ = 1, math.ceil(seconds / 0.2) do
		h.UIShim.advance(0.2)
		Pay.check()
	end
end

-- (mainQuestNow, issue 4722) dev's state: the server pays by itself, so the device asks for nothing (MainQuestNow.luau)
local function serverPays()
	return game:GetService("ReplicatedStorage"):GetAttribute("UIGatePin_mainQuestNow") ~= nil
end

local function open()
	h.flag("mainQuestNow", false)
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
			"goalTouch",
			"goalSnug",
			"hudDeclutter",
			"noDayDots",
			"goalPath",
			"goalCardFill",
			"goalAutoClaim",
			"questTapClaim",
			"mainQuestPays",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.closeAll()
	h.UI.setCoins(120)
	if not wired then
		wired = true
		h.UI.onGuidePress(function(kind)
			table.insert(asked, kind)
		end)
	end
	table.clear(asked)
	h.UI.setGuide(nil)
	goal(FIRST, true)
	h.UIShim.advance(0.5)
end

local function noClaim()
	local count = piece("Count")
	if piece("GoalButton") or not count or not string.find(count.Text, "Done!", 1, true) then
		error("mainQuestPays: the done quest does not show Done! alone", 0)
	end
end

return {
	scenes = {
		{
			"MainQuestPaysDone",
			function()
				if serverPays() then
					return
				end
				open()
				noClaim()
				h.UIShim.fire(h.UIShim.eventOf(piece("StartedTap"), "Activated"))
				if #asked > 0 then
					error("mainQuestPays: a tap on the done card asks for something", 0)
				end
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
				h.UIShim.advance(1)
				if not h.UI.recapOpen() then
					error("mainQuestPays: the scene's recap did not open", 0)
				end
				run(3)
				if #asked > 0 then
					error("mainQuestPays: it pays under the recap, where nobody sees it", 0)
				end
				h.UIShim.require(CLIENT .. "UI.Recap").close()
				h.UI.open("Shop")
				run(2)
				if #asked > 0 then
					error("mainQuestPays: it pays under an open window", 0)
				end
				h.UI.closeAll()
				h.UIShim.advance(0.6)
				noClaim()
			end,
		},
		{
			"MainQuestPaysNext",
			function()
				if serverPays() then
					return
				end
				open()
				run(1)
				if #asked ~= 1 or asked[1] ~= "claim" then
					error(`mainQuestPays: {#asked} asks for one done quest, not one claim`, 0)
				end
				noClaim()
				goal(FIRST + 1, false) -- the server paid and moved on
				if
					not (Comfort.reducedMotion() or Comfort.lessSparkle())
					and CoinFly.flying() < 3
				then
					error("mainQuestPays: no coins fly", 0)
				end
				run(1.6)
				if #asked ~= 1 then
					error("mainQuestPays: it asks for a quest that is not done", 0)
				end
				goal(FIRST + 1, true)
				run(1)
				if #asked ~= 2 or asked[2] ~= "claim" then
					error("mainQuestPays: the second quest does not pay by itself", 0)
				end
				noClaim()
			end,
		},
	},
	close = function()
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
		h.UI.setGuide(nil)
	end,
}
