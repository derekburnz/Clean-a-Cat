--!nocheck
-- ArrowHold (issue 4300, switch arrowHold): Derek saw the yellow arrow flash in the Expeditions window, beside Garden
-- Patrol and beside Auto fill. A goal's Go was still guiding (GuideController, played for real here), and each of its
-- looks cleared the arrow the expedition lesson had just put up. Each scene fails when a look of the goal's guide moves
-- or hides the lesson's arrow. ArrowHoldReady: a ready build's arrow is up when a goal starts guiding with nothing to
-- light; the ready arrow goes, and never stays behind with no guide that owns it.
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

local Players = game:GetService("Players")

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local GuideArrow = UIShim.require(CLIENT .. "UI.GuideArrow")
local GuideController = UIShim.require(CLIENT .. "Controllers.GuideController")
local GuideRules = UIShim.require("ReplicatedStorage.Shared.GuideRules")

local BuildViewRules = UIShim.require("ReplicatedStorage.Shared.BuildViewRules")

local READY = GuideRules.READY_ATTRIBUTE

local function pets()
	return {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Ghost", star = 1 },
	}
end

local function up()
	local layer = Players.LocalPlayer.PlayerGui:FindFirstChild("CleanACat_GuideArrow")
	local arrow = layer and layer:FindFirstChild("Arrow")
	return layer ~= nil and layer.Enabled and arrow ~= nil and arrow.Visible
end

-- Go on "Hire Jo", its window closed again, and the Expeditions board open with the goal still guiding.
local function open()
	for _, name in
		{
			"helpersWindow",
			"workers",
			"menuOnly",
			"goArrow",
			"catHotel",
			"expansionDoor",
			"hotelExpeditions",
			"expeditionBoard",
			"expeditionDesk",
			"arrowClear",
			"tripOnce",
			"arrowHold",
		}
	do
		h.flag(name, true)
	end
	Players.LocalPlayer:SetAttribute(READY, nil)
	GuideArrow.point(nil)
	GuideController.go("hireJo")
	h.UI.closeAll()
	UIShim.advance(1)
	h.UI.setExpeditions({ open = true, wins = {}, crews = {}, now = os.time() }, 0, pets())
	h.UI.open("Expeditions")
	UIShim.advance(1)
end

local function steady(step)
	local button = h.UI.expeditionPiece(step)
	if button == nil then
		error(`ArrowHold scene: no {step} button`, 0)
	end
	GuideArrow.point(button, "trip", TO_DO)
	UIShim.advance(0.6)
	for look = 1, 5 do
		GuideController.checkGuide()
		if GuideArrow.pointed() ~= button or not up() then
			error(`ArrowHold scene: look {look} of the goal's guide took the {step} arrow away`, 0)
		end
		UIShim.advance(0.2)
	end
end

return {
	scenes = {
		{
			"ArrowHoldEasy",
			function()
				open()
				steady("easy")
			end,
		},
		{
			"ArrowHoldFill",
			function()
				open()
				local card = h.UI.windowFrame("Expeditions"):FindFirstChild("Tripeasy", true)
				UIShim.fire(UIShim.eventOf(card, "Activated"))
				steady("fill")
			end,
		},
		{
			"ArrowHoldReady",
			function()
				h.hud(true)
				h.allButtons(true)
				for _, name in
					{
						"helpersWindow",
						"workers",
						"menuOnly",
						"goArrow",
						"readyArrow",
						"rowFinish",
						"buildWindow",
						"buildTabs",
						"builds",
						"tubBuilds",
						"buildCatalogue",
						"menuIcons",
					}
				do
					h.flag(name, true)
				end
				h.flag("arrowHold", true)
				Players.LocalPlayer:SetAttribute(READY, nil)
				GuideArrow.point(nil)
				h.UI.closeAll()
				local builds = BuildViewRules.builds({}, {}, 1000, function(name: string): boolean
					return game:GetService("ReplicatedStorage"):GetAttribute("LiveFlag_" .. name)
						== true
				end)
				builds[1].state = "ready"
				h.UI.setBuild(builds, {})
				h.UI.setHelpers({}, true, true) -- no Hire button: the goal finds nothing to light
				UIShim.advance(1)
				GuideController.checkReady()
				local lit = GuideArrow.pointed()
				if lit == nil then
					error("ArrowHold scene: no arrow for the ready build", 0)
				end
				GuideController.go("hireJo")
				if GuideArrow.pointed() ~= nil and GuideArrow.pointed() ~= lit then
					error("ArrowHold scene: the goal found something to light", 0)
				end
				for _ = 1, 3 do
					GuideController.checkGuide()
					GuideController.checkReady()
				end
				if GuideArrow.pointed() ~= nil then
					error("ArrowHold scene: the ready build's arrow stayed behind", 0)
				end
			end,
		},
	},
	close = function()
		-- the goal is done: its guide ends
		Players.LocalPlayer:SetAttribute(READY, true)
		GuideController.checkGuide()
		Players.LocalPlayer:SetAttribute(READY, nil)
		GuideArrow.point(nil)
	end,
}
