--!nocheck
-- GoAfford (issue 4295, switch goAfford; Derek 2026-12-24: "don't keep showing arrow pointing to build for cat hotel
-- unless they can afford it"). Plays GuideController's own Go on "Open the Cat Hotel". Each scene fails on a miss.
--   GoAffordShort    too few coins: Go opens Build with no arrow on the row, and none on the HUD once it is closed
--   GoAffordTub      the same for "Build the Third Tub" (Derek: "same with tub upgrade")
--   GoAffordCan      the coins arrive with the window closed: the arrow shows beside the HUD's Build button
--   GoAffordReady    a ready build's own arrow shows while the hotel's waits, and stays when that goal's guide ends
--   GoAffordStuck    (issue 4365, switch stuckAfford) the idle hand has no button to point at with too few coins, and
--                    has the HUD's Build button once the coins are there
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local Stuck = h.UIShim.require(CLIENT .. "Controllers.StuckPointerController")
local BuildViewRules = h.UIShim.require("ReplicatedStorage.Shared.BuildViewRules")
local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
local GuideViewRules = h.UIShim.require("ReplicatedStorage.Shared.GuideViewRules")
local player = game:GetService("Players").LocalPlayer

local HOTEL = GuideViewRules.target("hotel").row
local SHORT = 100 -- coins: too few for the hotel at 1,500, and at 400 with spaEarly on (issue 4765)

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

-- One turn of GuideController's own loop. Start itself waits for the server's remotes, and its loop would go on
-- pointing in the scenes after this file.
local function look()
	Guide.check()
	h.UIShim.advance(0.3)
	Guide.check()
end

-- The Build rows with the hotel for sale, for a player with `coins`; `ready` names a build waiting for its tap.
local function rows(coins, ready)
	local built = { SecondTub = true, SpaTier2 = true }
	local builds = BuildViewRules.builds({}, built, 1000, isOn, 1, ready or {})
	local price = nil
	for _, row in builds do
		if row.id == HOTEL then
			assert(row.state == "buy", `the hotel's row is {row.state}`)
			price = row.price
		end
	end
	assert(price, "no hotel row for sale")
	h.UI.setCoins(coins)
	h.UI.setBuild(BuildViewRules.markShort(builds, coins), {})
	return price
end

local function go(coins, ready, goal)
	h.allButtons(true)
	for _, name in
		{
			"buildWindow",
			"buildTabs",
			"builds",
			"tubBuilds",
			"dirtLevels",
			"catHotel",
			"expansionDoor",
			"buildLines",
			"spaTiers",
			"hotelEarly",
			"menuOnly",
			"rowFinish",
			"readyArrow",
			"goStarted",
			"guideGo",
			"goArrow",
			"goAfford",
		}
	do
		h.flag(name, true)
	end
	GuideArrow.point(nil)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, 21)
	rows(coins, ready)
	Guide.go(goal or "hotel")
	look()
end

local function none(where)
	look()
	assert(GuideArrow.pointed() == nil, `an arrow {where} the player cannot pay for`)
end

-- A build waits for its tap only with buildInstant off (issue 4733: a bought build stands at once). Dev has the switch
-- on, so it is held off here and put back.
local function timed(hold)
	local storage = game:GetService("ReplicatedStorage")
	storage:SetAttribute(
		"LiveFlag_buildInstant",
		not hold and storage:GetAttribute("UIGatePin_buildInstant") == true
	)
end

return {
	scenes = {
		{
			"GoAffordShort",
			function()
				go(SHORT)
				assert(h.UI.isOpen("Build"), "Go did not open Build")
				none("on the row")
				h.UI.close("Build")
				none("on the HUD at a build")
			end,
		},
		{
			"GoAffordTub",
			function()
				go(324, nil, "thirdTub")
				assert(h.UI.isOpen("Build"), "Go did not open Build")
				none("on the row")
				h.UI.close("Build")
				none("on the HUD at a build")
			end,
		},
		{
			"GoAffordCan",
			function()
				go(SHORT)
				h.UI.close("Build")
				none("on the HUD at a build")
				rows(1000000)
				look()
				local button = h.UI.sideButton("Build")
				assert(button and button.Visible, "no Build button on the HUD")
				assert(GuideArrow.pointed() == button, "no arrow at Build with the coins there")
			end,
		},
		{
			"GoAffordReady",
			function()
				timed(true)
				go(SHORT, { ThirdTub = true })
				h.UI.close("Build")
				look()
				local button = h.UI.sideButton("Build")
				assert(button and button.Visible, "no Build button on the HUD")
				assert(GuideArrow.pointed() == button, "no arrow at Build for the ready build")
				player:SetAttribute(GuideRules.AT_ATTRIBUTE, 22)
				look()
				assert(GuideArrow.pointed() == button, "the ready arrow went with the goal's")
			end,
		},
		{
			"GoAffordStuck",
			function()
				h.flag("stuckAfford", true)
				go(SHORT)
				h.UI.close("Build")
				h.UIShim.advance(0.3)
				local button = h.UI.sideButton("Build")
				assert(button and button.Visible, "no Build button on the HUD")
				assert(
					Stuck.buttonFor("hotel") == nil,
					"the idle hand points at Build for a hotel the player cannot pay for"
				)
				rows(1000000)
				assert(
					Stuck.buttonFor("hotel") == button,
					"no idle hand at Build with the coins there"
				)
			end,
		},
	},
	close = function()
		timed(false)
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		look()
		GuideArrow.point(nil)
	end,
}
