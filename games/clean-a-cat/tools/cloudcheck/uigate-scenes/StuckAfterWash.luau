--!nocheck
-- StuckAfterWash (issue 4821, switch stuckAfterWash): the idle hand of stuckPointer for a player who stands still.
-- Plays StuckPointerController's own looks. Each scene fails (a script error, which the gate counts) on a miss.
--   StuckAfterWash       the real ScrubController washes a cat (h.washCat, HireSpot.luau): no hint during the wash or
--                        while the cat leaves, none for a while after it, then the card and the hand on the goal's
--                        button, though the tub still says "done". With the switch off it never comes (the bug)
--   StuckAfterWashQuiet  no hint with a cat in the arms, Suds still in his box, a scene's camera or a
--                        window; a full wait after it; gone at once with a cat picked up; no hand under the yellow arrow
-- Both run at one phone size: they stand still for minutes, and the answer is the same at every size. How the hint looks at
-- each size is the scenes StuckPointer and StuckPointerCardOnly in uigate-scenes.luau.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Hints = h.UIShim.require(CLIENT .. "UI.Hints")
local StuckPointer = h.UIShim.require(CLIENT .. "UI.StuckPointer")
local Stuck = h.UIShim.require(CLIENT .. "Controllers.StuckPointerController")
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local GuideViewRules = h.UIShim.require(SHARED .. "GuideViewRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local StuckRules = h.UIShim.require(SHARED .. "StuckRules")
local SudsRules = h.UIShim.require(SHARED .. "SudsRules")
local player = game:GetService("Players").LocalPlayer

local SWITCH = "stuckAfterWash"
local WAIT = StuckRules.IDLE_SECONDS

-- The controller's own looks for `seconds` of standing still.
local function idle(seconds)
	for _ = 1, seconds do
		h.UIShim.advance(1, 0.5)
		Stuck.check()
	end
end

local function none(what)
	if StuckPointer.isShown() then
		error(`stuckAfterWash: {what}: the hint shows`, 0)
	end
end

local function hand()
	local layer = player.PlayerGui:FindFirstChild("StuckPointer")
	local piece = layer and layer:FindFirstChild("Hand")
	return piece ~= nil and piece.Visible
end

local function shown(what)
	if not StuckPointer.isShown() then
		error(`stuckAfterWash: {what}: no hint`, 0)
	end
	if not hand() then
		error(`stuckAfterWash: {what}: the card has no hand with it`, 0)
	end
end

-- A goal whose HUD button is there to point at; `skip` such goals first, so a scene gets one no hint was for yet.
local function goal(skip)
	h.allButtons(true)
	h.flag("stuckPointer", true)
	h.flag(SWITCH, true)
	h.hud(true)
	h.UI.closeAll()
	h.UI.hideBubble()
	Hints.set(true)
	h.UI.setCoins(1000000)
	GuideArrow.point(nil)
	StuckPointer.build(player:WaitForChild("PlayerGui"), function() end)
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	h.UIShim.advance(1)
	for at = 1, 80 do
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, at)
		local step = GuideRules.stepNow(at, LiveFlags.isOn)
		local id = if step then step.id else nil
		local button = if id then Stuck.buttonFor(id) else nil
		if button then
			if skip == 0 then
				h.UI.setGuide(GuideViewRules.line(at, 0, false, false))
				return id, button
			end
			skip -= 1
		end
	end
	error("stuckAfterWash: no goal with a button on the HUD", 0)
end

return {
	scenes = {
		{
			"StuckAfterWash",
			function()
				goal(0)
				h.washCat(Stuck, function(moment)
					if moment == "leaving" then
						Stuck.check()
						none("the washed cat on its way out")
					elseif moment == "done" then
						h.flag(SWITCH, false)
						idle(WAIT + 5)
						none("the switch off")
						h.flag(SWITCH, true)
						h.UI.open("Shop") -- something useful: the time starts over
						Stuck.check()
						h.UI.closeAll()
						idle(WAIT - 5)
						none("a moment after the wash")
						idle(7)
						shown("standing still after a wash")
					else
						idle(WAIT + 5)
						none(`a cat in the tub ({moment})`)
					end
				end)
			end,
		},
		{
			"StuckAfterWashQuiet",
			function()
				h.flag("washView", false)
				if workspace.CurrentCamera.ViewportSize.X ~= 844 or LiveFlags.isOn("washView") then
					return -- another size, or dev's switch state: the same as h.washCat
				end
				local id, button = goal(1)
				local camera = workspace.CurrentCamera
				local cameraWas = camera.CameraType
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				idle(WAIT + 5)
				none("a cat in the arms")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
				player:SetAttribute(SudsRules.BOX_ATTRIBUTE, true)
				idle(WAIT + 5)
				none("Suds in his box")
				player:SetAttribute(SudsRules.BOX_ATTRIBUTE, nil)
				camera.CameraType = Enum.CameraType.Scriptable
				idle(WAIT + 5)
				none("a scene with the camera")
				camera.CameraType = cameraWas
				h.UI.open("Shop")
				idle(WAIT + 5)
				none("a window open")
				h.UI.closeAll()
				idle(WAIT - 5)
				none("a moment after the window")
				idle(7)
				shown("standing still")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				Stuck.check()
				none("a cat picked up")
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.DOOR)
				GuideArrow.point(button, nil, {
					can = function()
						return button.Visible
					end,
					done = function()
						return not button.Visible
					end,
				})
				if Stuck.buttonFor(id) ~= nil then
					error("stuckAfterWash: the hand is on the button the yellow arrow is on", 0)
				end
				GuideArrow.point(nil)
				if Stuck.buttonFor(id) ~= button then
					error("stuckAfterWash: no hand once the yellow arrow has gone", 0)
				end
			end,
		},
	},
	close = function()
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(CarryRules.ATTRIBUTE, nil)
		player:SetAttribute(SudsRules.BOX_ATTRIBUTE, nil)
		StuckPointer.hide()
		h.UI.setGuide(nil)
	end,
}
