--!nocheck
-- QuickTips (issue 2595, Review-QA on PR 2639): Suds's quick tip card (switch sudsQuickTip) as an OK card with its
-- picture and as a "Show me" card that opens a window; the yellow arrow (switch showMeArrow, UI/GuideArrow) beside the
-- Bubble Soap row's Buy in the Build window, and on the HUD's Build button once the window is closed; the wash HUD
-- with noStepCount (the checklist alone on a big screen, the step's words alone on a short one, the bow step).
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

local UIShim = h.UIShim
local BubbleRules = UIShim.require("ReplicatedStorage.Shared.BubbleRules")
local GuideArrow = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.GuideArrow")
local BuildWindow = UIShim.require("StarterPlayer.StarterPlayerScripts.Client.UI.BuildWindow")

local BUILD_FLAGS = {
	"buildWindow",
	"buildTabs",
	"builds",
	"toolsBoard",
	"bowTiers",
	"tubBuilds",
	"dirtLevels",
	"showLit",
	"showMeArrow",
}
local OFF_AFTER = { "sudsBubble", "sudsQuickTip", "showMeArrow", "noStepCount", "washChecklist" }

local function isOn(name: string): boolean
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function quickCard(id: string, opensWindow: boolean)
	h.allButtons(true)
	h.flag("sudsBubble", true)
	h.flag("sudsQuickTip", true)
	h.UI.showBubble(BubbleRules.asQuick(BubbleRules.get(id), opensWindow, isOn))
end

local function buildOpen()
	h.hud(true)
	for _, name in BUILD_FLAGS do
		h.flag(name, true)
	end
	local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
	h.UI.setBuild(
		BuildViewRules.builds({}, { SecondTub = true }, 1000, isOn),
		BuildViewRules.upgrades(isOn, function(id: string): boolean
			return id == "none"
		end, "Ribbon")
	)
	h.UI.lightBuild("tool", "BubbleSoap")
end

local function wash(stage, fraction, step)
	h.hud(true)
	h.flag("washChecklist", true)
	h.flag("noStepCount", true)
	h.UI.setCoins(999999)
	h.UI.setWashPlan({ "bath", "claws" })
	h.UI.setWashStage(stage)
	h.UI.setWashMeter(fraction, step)
end

return {
	scenes = {
		{
			"QuickTipOk",
			function()
				quickCard("firstCustomer", false)
			end,
		},
		{
			"QuickTipShowMe",
			function()
				quickCard("newSoap", true)
			end,
		},
		{
			"ShowMeArrowRow",
			function()
				buildOpen()
				GuideArrow.point(BuildWindow.buttonFor("tool", "BubbleSoap"), nil, TO_DO)
				assert(GuideArrow.isShown(), "no arrow beside Bubble Soap's Buy")
			end,
		},
		{
			"ShowMeArrowHud",
			function()
				h.allButtons(true)
				h.flag("showMeArrow", true)
				local button = h.UI.sideButton("Build")
				assert(button, "no HUD Build button")
				GuideArrow.point(button, nil, TO_DO)
			end,
		},
		{
			"NoStepCountWash",
			function()
				wash("clean", 0.35, "brush")
			end,
		},
		{
			"NoStepCountBow",
			function()
				wash("fluffed", nil, nil)
			end,
		},
	},
	close = function()
		GuideArrow.point(nil)
		for _, name in OFF_AFTER do
			h.flag(name, false)
		end
	end,
}
