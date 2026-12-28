--!nocheck
-- MainQuestNow (issue 4722, switch mainQuestNow): the server pays a finished Main Quest at once, whatever is on screen,
-- and the card shows it the moment it can be seen. Each scene fails (a script error, which the gate counts) on a miss.
--   MainQuestNowRecap   paid under the recap: the card keeps the done quest, and within SOON seconds of the recap closing
--                       the coins fly and the next quest is up. The device asks the server for nothing
--   MainQuestNowMenu    two quests paid under an open window show once, together, when it closes
--   MainQuestNowSeen    paid in plain view: the coins fly within SOON seconds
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
			"mainQuestPays",
			"mainQuestNow",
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
		error("mainQuestNow: the done quest does not show Done! alone", 0)
	end
end


local SOON = 0.4 -- seconds; with mainQuestPays alone it took 1.4 and the server's answer

local function shows(text)
	local words = piece("Words")
	return words ~= nil and words.Text == text
end

-- the words of the quest at `at`
local function wordsOf(at)
	return GuideViewRules.line(at, 0, false, false).text
end

local function flies()
	return Comfort.reducedMotion() or Comfort.lessSparkle() or CoinFly.flying() >= 3
end

local function recapUp()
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
		error("mainQuestNow: the scene's recap did not open", 0)
	end
end

-- the pay is still to be shown: the done quest is on the card and no coin has left
local function kept()
	if not h.UI.questPaid() or CoinFly.flying() > 0 then
		error("mainQuestNow: the pay was shown where nobody sees it", 0)
	end
end

local function shown(at)
	if h.UI.questPaid() or not flies() then
		error(`mainQuestNow: no coins fly {SOON} s after the card is in plain view`, 0)
	end
	if not shows(wordsOf(at)) then
		error("mainQuestNow: the next quest is not on the card", 0)
	end
	if #asked > 0 then
		error("mainQuestNow: the device asks for a quest the server pays", 0)
	end
end

return {
	scenes = {
		{
			"MainQuestNowRecap",
			function()
				open()
				noClaim()
				recapUp()
				goal(FIRST + 1, false) -- the server paid and moved on
				run(2)
				kept()
				h.UIShim.require(CLIENT .. "UI.Recap").close()
				run(SOON)
				shown(FIRST + 1)
			end,
		},
		{
			"MainQuestNowMenu",
			function()
				open()
				h.UI.open("Shop")
				h.UIShim.advance(0.3)
				goal(FIRST + 1, true) -- one paid, and the next was done already
				run(0.4)
				goal(FIRST + 2, false)
				run(1)
				kept()
				h.UI.closeAll()
				run(SOON)
				shown(FIRST + 2)
				h.UIShim.advance(2)
				run(0.4)
				if CoinFly.flying() > 0 then
					error("mainQuestNow: the same pay is shown twice", 0)
				end
			end,
		},
		{
			"MainQuestNowSeen",
			function()
				open()
				noClaim()
				goal(FIRST + 1, false)
				run(SOON)
				shown(FIRST + 1)
			end,
		},
	},
	close = function()
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
		h.UI.setGuide(nil)
	end,
}
