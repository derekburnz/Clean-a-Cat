--!nocheck
-- ArrowGate (issue 4607, switch arrowGate; Derek 2026-12-25: "floating arrows staying after the task is done, or arrows
-- showing when it's something they can't currently do"). Each scene fails on a miss, and with the switch off.
--   ArrowGateLocked   a goal's row is locked: no arrow on it, on the HUD or from the idle hand; they come once it opens
--   ArrowGateBusy     the one builder is busy (a tap would offer the paid second builder): none either, till it is free
--   ArrowGateGift     no play gift ready yet: none; one is ready: the arrow; it is taken: gone
--   ArrowGateDone     an arrow, a floor trail and the pointer over a cat go by themselves once the task is done, with
--                     nobody taking them away, and one handed over with no answer never shows
--   ArrowGateOwn      a guide that ends takes away its own floor trail only
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local PickupPointer = h.UIShim.require(CLIENT .. "Effects.PickupPointer")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local Stuck = h.UIShim.require(CLIENT .. "Controllers.StuckPointerController")
local ArrowGateRules = h.UIShim.require(SHARED .. "ArrowGateRules")
local BuildViewRules = h.UIShim.require(SHARED .. "BuildViewRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local PlayGiftRules = h.UIShim.require(SHARED .. "PlayGiftRules")
local player = game:GetService("Players").LocalPlayer

local HERE = Vector3.new(12, 0, 30)
local THERE = Vector3.new(-20, 0, 45)

local function isOn(name)
	return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name) == true
end

local function flags()
	h.allButtons(true)
	for _, name in
		{
			"buildWindow",
			"buildTabs",
			"builds",
			"tubBuilds",
			"catHotel",
			"expansionDoor",
			"buildLines",
			"spaTiers",
			"hotelEarly",
			"busyRows",
			"menuOnly",
			"goStarted",
			"guideGo",
			"goArrow",
			"goAfford",
			"stuckAfford",
			"goPlayGift",
			"hudQuick",
			"playGifts",
			"trailLine",
			"goalArrow",
			"arrowGate",
		}
	do
		h.flag(name, true)
	end
	GuideArrow.clear()
	player:SetAttribute(GuideRules.AT_ATTRIBUTE, 21)
end

local function look()
	Guide.check()
	h.UIShim.advance(0.3)
	Guide.check()
end

-- The Build rows of a rich player: `built` what stands, `running` what the builder is on; `state` is what the row
-- `id` must come out as, so the scene cannot pass on a row that is something else.
local function rows(id, built, running, state, busy)
	local builds = BuildViewRules.builds(running, built, 1000, isOn, 1, {})
	for _, row in builds do
		if row.id == id then
			assert(
				row.state == state and (row.busy == true) == busy,
				`{id} is {row.state}, busy {row.busy}`
			)
			h.UI.setCoins(1000000)
			h.UI.setBuild(BuildViewRules.markShort(builds, 1000000), {})
			return
		end
	end
	error(`no row {id}`)
end

local function none(goal, window, why)
	look()
	assert(GuideArrow.pointed() == nil, `an arrow with the window open: {why}`)
	h.UI.close(window)
	look()
	assert(GuideArrow.pointed() == nil, `an arrow on the HUD: {why}`)
	assert(Stuck.buttonFor(goal) == nil, `the idle hand points at {window}: {why}`)
end

local function shown(goal, window, why)
	look()
	local button = h.UI.sideButton(window)
	assert(button and button.Visible, `no {window} button on the HUD`)
	assert(GuideArrow.pointed() == button, `no arrow at {window}: {why}`)
	if isOn("stuckAfterWash") then
		-- (issue 4821) one arrow a step: the hand leaves the button to the arrow, and may have it with the arrow away
		assert(Stuck.buttonFor(goal) == nil, `the arrow and the idle hand both at {window}: {why}`)
		GuideArrow.clear()
		assert(Stuck.buttonFor(goal) == button, `no idle hand at {window}: {why}`)
		look()
		assert(GuideArrow.pointed() == button, `the arrow did not come back at {window}: {why}`)
		return
	end
	assert(Stuck.buttonFor(goal) == button, `no idle hand at {window}: {why}`)
end

-- A busy builder holds a row only with buildInstant off (issue 4733: a bought build stands at once). Dev has the switch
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
			"ArrowGateLocked",
			function()
				flags()
				local hotel = GuideViewRules.target("hotel").row
				rows(hotel, { SecondTub = true }, {}, "locked", false)
				Guide.go("hotel")
				assert(h.UI.isOpen("Build"), "Go did not open Build")
				none("hotel", "Build", "the row is locked")
				rows(hotel, { SecondTub = true, SpaTier2 = true }, {}, "buy", false)
				shown("hotel", "Build", "the row is open now")
			end,
		},
		{
			"ArrowGateBusy",
			function()
				timed(true)
				flags()
				local hotel = GuideViewRules.target("hotel").row
				local built = { SecondTub = true, SpaTier2 = true }
				local garden = h.UIShim.require(SHARED .. "BuildRules").ITEMS.Garden
				rows(
					hotel,
					built,
					{ [garden.slot] = { item = "Garden", endsAt = 1060 } },
					"buy",
					true
				)
				Guide.go("hotel")
				none("hotel", "Build", "the builder is busy")
				rows(hotel, built, {}, "buy", false)
				shown("hotel", "Build", "the builder is free")
			end,
		},
		{
			"ArrowGateGift",
			function()
				flags()
				local side = h.UIShim.require(CLIENT .. "UI.HUD.SideButtons")
				side.setOffered("PlayGifts", true)
				local now = workspace:GetServerTimeNow()
				player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, 0)
				player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, now)
				Guide.go("playGift")
				none("playGift", "PlayGifts", "no gift is ready")
				player:SetAttribute(
					PlayGiftRules.START_ATTRIBUTE,
					now - PlayGiftRules.steps()[1].at - 1
				)
				shown("playGift", "PlayGifts", "a gift is ready")
				player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, 1)
				look()
				assert(GuideArrow.pointed() == nil, "the arrow stayed after the gift was taken")
			end,
		},
		{
			"ArrowGateDone",
			function()
				flags()
				local todo = true
				local why = ArrowGateRules.during(function()
					return todo
				end)
				local button = h.UI.sideButton("Build")
				GuideArrow.point(button, "goal", why)
				FloorTrail.show(HERE, why)
				PickupPointer.show(HERE, why)
				h.UIShim.advance(0.3)
				assert(GuideArrow.pointed() == button, "the arrow went with the task still to do")
				assert(FloorTrail.target() == HERE, "the trail went with the task still to do")
				assert(PickupPointer.target() == HERE, "the pointer went with the task still to do")
				todo = false
				h.UIShim.advance(0.3)
				assert(GuideArrow.pointed() == nil, "the arrow stayed after the task was done")
				assert(FloorTrail.target() == nil, "the trail stayed after the task was done")
				assert(PickupPointer.target() == nil, "the pointer stayed after the task was done")
				GuideArrow.point(button, "goal")
				FloorTrail.show(HERE)
				PickupPointer.show(HERE)
				assert(
					GuideArrow.pointed() == nil
						and FloorTrail.target() == nil
						and PickupPointer.target() == nil,
					"an arrow with no answer showed"
				)
			end,
		},
		{
			"ArrowGateOwn",
			function()
				flags()
				local why = ArrowGateRules.during(function()
					return true
				end)
				FloorTrail.show(HERE, why)
				FloorTrail.show(THERE, why) -- another guide takes the trail over
				FloorTrail.hideOwn(HERE)
				assert(FloorTrail.target() == THERE, "a guide that ended took another's trail")
				FloorTrail.hideOwn(THERE)
				assert(FloorTrail.target() == nil, "its own trail stayed")
			end,
		},
	},
	close = function()
		timed(false)
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(PlayGiftRules.START_ATTRIBUTE, nil)
		player:SetAttribute(PlayGiftRules.GOT_ATTRIBUTE, nil)
		look()
		GuideArrow.clear()
		FloorTrail.hide()
		PickupPointer.hide()
	end,
}
