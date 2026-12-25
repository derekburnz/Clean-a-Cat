--!nocheck
-- FirstQuestPays (issue 4575, switch firstQuestPays): the first Main Quest pays by itself after the 2nd cat. Each scene
-- fails (a script error, which the gate counts) on a miss.
--   FirstQuestPaysDone   the done first quest's card shows Done! with no Claim, a tap on it does nothing, and nothing is
--                        asked for while the recap is up
--   FirstQuestPaysNext   with the recap gone the claim is asked for once, the coins fly and the next quest shows; done,
--                        that one shows its Claim and is never asked for without a tap
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local Pay = h.UIShim.require(CLIENT .. "Controllers.FirstQuestPayController")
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

local function open()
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
			"firstQuestPays",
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
		error("firstQuestPays: the done first quest does not show Done! alone", 0)
	end
end

return {
	scenes = {
		{
			"FirstQuestPaysDone",
			function()
				open()
				noClaim()
				h.UIShim.fire(h.UIShim.eventOf(piece("StartedTap"), "Activated"))
				if #asked > 0 then
					error("firstQuestPays: a tap on the done card asks for something", 0)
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
					error("firstQuestPays: the scene's recap did not open", 0)
				end
				run(3)
				if #asked > 0 then
					error("firstQuestPays: it pays under the recap, where nobody sees it", 0)
				end
				h.UIShim.require(CLIENT .. "UI.Recap").close()
				h.UIShim.advance(0.6)
				noClaim()
			end,
		},
		{
			"FirstQuestPaysNext",
			function()
				open()
				run(1.8)
				if #asked ~= 1 or asked[1] ~= "claim" then
					error(`firstQuestPays: {#asked} asks for the first quest, not one claim`, 0)
				end
				noClaim()
				goal(FIRST + 1, false) -- the server paid and moved on
				if
					not (Comfort.reducedMotion() or Comfort.lessSparkle())
					and CoinFly.flying() < 3
				then
					error("firstQuestPays: no coins fly", 0)
				end
				run(1.6)
				goal(FIRST + 1, true)
				run(3)
				local button = piece("GoalButton")
				if #asked ~= 1 or not button or button.Text ~= GuideViewRules.CLAIM then
					error("firstQuestPays: the second quest does not wait for its Claim", 0)
				end
			end,
		},
	},
	close = function()
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
		h.UI.setGuide(nil)
	end,
}
