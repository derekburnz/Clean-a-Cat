--!nocheck
-- BellIntroWash (issue 4166, switch introNoWash; Derek 2026-12-23: "after like 3rd cat showed camera in middle of map
-- during a wash minigame"): the real Spa/WashView on its way in under a cover that has not swapped yet, as between
-- "Put in tub" and the veil's swap, with the Event Booth intro owed. WashView.active() is false there, and the intro
-- (Controllers/BellIntroController) started and took the camera to the Event Booth over the wash. It fails (a script
-- error, which the gate counts) when the intro would start on the way in, while the view is up or in the release
-- grace with the view held again, and when it does not start once the wash is over. With the switch off it checks the
-- old gap is back (the switch is the rollback). The camera's handle (Effects/WashCamera.enter) is a stand-in, as in
-- ViewSteady: the gate has no render step. Nothing is drawn; the scene shows no window.
local h = ...

local Players = game:GetService("Players")

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local WashView = h.UIShim.require(CLIENT .. "Spa.WashView")
local WashCamera = h.UIShim.require(CLIENT .. "Effects.WashCamera")
local Intro = h.UIShim.require(CLIENT .. "Controllers.BellIntroController")
local LiveFlags = h.UIShim.require("ReplicatedStorage.Shared.LiveFlags")

local REASON = "bellIntroWashScene"

local function fail(what)
	error("introNoWash: " .. what, 0)
end

local function fakeEnter()
	return {
		exit = function(done)
			if done then
				done()
			end
		end,
		destroy = function() end,
		moveTo = function() end,
		steer = function()
			return true
		end,
	}
end

local function wash()
	local player = Players.LocalPlayer
	local real = WashCamera.enter
	WashCamera.enter = fakeEnter
	-- the cover holds its swap until the scene calls it: the way in lasts as long as the scene wants
	local swaps = {}
	WashView.setTransition(function(swap)
		table.insert(swaps, swap)
	end)
	local function swapAll()
		local waiting = swaps
		swaps = {}
		for _, swap in waiting do
			swap()
		end
	end
	local ok, why = pcall(function()
		for _, name in { "bellIntro", "introAfterRecap", "washView", "washScreen", "washGlide" } do
			h.flag(name, true)
		end
		h.flag("introNoWash", true)
		h.UI.showBellIntro(nil)
		h.UI.closeAll()
		player:SetAttribute("BellIntro", true)
		h.UIShim.advance(2)
		if not Intro.calm() then
			fail("the intro does not start on a calm screen")
		end

		-- "Put in tub": the view is held and on its way in, not up yet
		WashView.set(REASON, true)
		if WashView.active() then
			fail("the scene's cover did not hold the way in: the gap is not played")
		end
		if Intro.calm() then
			fail("the intro would start while the wash view is on its way in")
		end
		h.UIShim.advance(1.2) -- the intro looks once a second: still on the way in at its next look
		if Intro.calm() then
			fail("the intro would start a second into the way in")
		end

		-- the cover swaps: the view is up
		swapAll()
		if not WashView.active() then
			fail("the wash view never came up")
		end
		if Intro.calm() then
			fail("the intro would start over the wash")
		end

		-- the reason lets go and takes it again inside the release grace (the next cat sits down at once)
		WashView.set(REASON, false)
		WashView.set(REASON, true)
		if Intro.calm() then
			fail("the intro would start in the release grace with the view held again")
		end

		-- the wash is over: the view goes down under its cover, and the intro may start
		WashView.set(REASON, false)
		for _ = 1, 30 do
			h.UIShim.advance(0.1)
			swapAll()
			if not WashView.wanted() then
				break
			end
		end
		if WashView.wanted() then
			fail("the wash view never went down")
		end
		h.UIShim.advance(2)
		if not Intro.calm() then
			fail("the intro does not start after the wash is over")
		end

		-- the switch off is the old check. A dev size pins every switch dev has on: nothing to check there.
		h.flag("introNoWash", false)
		if not LiveFlags.isOn("introNoWash") then
			WashView.set(REASON, true)
			if not Intro.calm() then
				fail("with the switch off the old check is not back")
			end
		end
	end)
	pcall(function()
		WashView.set(REASON, false)
		for _ = 1, 30 do
			h.UIShim.advance(0.1)
			swapAll()
			if not WashView.wanted() then
				break
			end
		end
	end)
	WashView.setTransition(nil)
	WashCamera.enter = real
	player:SetAttribute("BellIntro", nil)
	if not ok then
		error(why, 0)
	end
end

-- (switch introDoorCat, issue 4485) a cat waiting at the counter does not hold the intro back, one in the arms does, and
-- the first two main quests come first.
local function counter()
	local player = Players.LocalPlayer
	local GuideRules = h.UIShim.require("ReplicatedStorage.Shared.GuideRules")
	local ok, why = pcall(function()
		for _, name in { "bellIntro", "introAfterRecap", "introNoWash", "introDoorCat" } do
			h.flag(name, true)
		end
		h.UI.showBellIntro(nil)
		h.UI.closeAll()
		player:SetAttribute("BellIntro", true)
		player:SetAttribute("CarryCat", "door")
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.VARIETY_BASE + 2)
		h.UIShim.advance(2)
		if Intro.calm() then
			error(
				"introDoorCat: the intro would start before the first two main quests are claimed",
				0
			)
		end
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.VARIETY_BASE + 3)
		if not Intro.calm() then
			error("introDoorCat: a cat waiting at the counter keeps the intro away", 0)
		end
		player:SetAttribute("CarryCat", "arms")
		if Intro.calm() then
			error("introDoorCat: the intro would start with a cat in the arms", 0)
		end
		player:SetAttribute("CarryCat", "door")
		h.flag("introDoorCat", false)
		if not LiveFlags.isOn("introDoorCat") and Intro.calm() then
			error("introDoorCat: with the switch off the old check is not back", 0)
		end
	end)
	player:SetAttribute("BellIntro", nil)
	player:SetAttribute("CarryCat", nil)
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
	if not ok then
		error(why, 0)
	end
end

return {
	scenes = {
		{ "BellIntroWash", wash },
		{ "BellIntroCounter", counter },
	},
	close = function()
		h.UI.showBellIntro(nil)
	end,
}
