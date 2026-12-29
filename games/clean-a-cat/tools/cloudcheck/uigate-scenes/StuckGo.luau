--!nocheck
-- StuckGo (issue 4968, switch stuckGo): the idle hand's card and Go on the quest "Get a Market gift", with the real
-- GuideController and StuckPointerController and a Market stand of its own in the town.
--   StuckGo  no card while Go's floor arrow leads the player, though that takes longer than the idle time; the card a
--            full idle time after the arrow has gone; a press on the goal card's Go starts the time over; another
--            guide's floor arrow does not hold the card
-- It fails (a script error, which the gate counts) on a miss. It runs at one phone size: it stands still for minutes and
-- the answer is the same at every size.
local h = ...

local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FloorTrail = h.UIShim.require(CLIENT .. "Spa.FloorTrail")
local GuideArrow = h.UIShim.require(CLIENT .. "UI.GuideArrow")
local Hints = h.UIShim.require(CLIENT .. "UI.Hints")
local StuckPointer = h.UIShim.require(CLIENT .. "UI.StuckPointer")
local Guide = h.UIShim.require(CLIENT .. "Controllers.GuideController")
local Stuck = h.UIShim.require(CLIENT .. "Controllers.StuckPointerController")
local CarryRules = h.UIShim.require(SHARED .. "CarryRules")
local GuideRules = h.UIShim.require(SHARED .. "GuideRules")
local LiveFlags = h.UIShim.require(SHARED .. "LiveFlags")
local SpaLayout = h.UIShim.require(SHARED .. "SpaLayout")
local StuckRules = h.UIShim.require(SHARED .. "StuckRules")
local TownPropRules = h.UIShim.require(SHARED .. "TownPropRules")
local player = game:GetService("Players").LocalPlayer

local WAIT = StuckRules.IDLE_SECONDS
local QUEST = "visitStall"
local WALK = WAIT + 15 -- longer than the idle time, shorter than marketLead's arrow
local TO_DO = {
	can = function()
		return true
	end,
	done = function()
		return false
	end,
}

local shown = false
local made = {} -- what this file put in the Workspace

local function check(ok, what)
	if not ok then
		error(`stuckGo: {what}`, 0)
	end
end

local function folder(parent, name)
	local found = parent:FindFirstChild(name)
	if found == nil then
		found = Instance.new("Folder")
		found.Name = name
		found.Parent = parent
		table.insert(made, found)
	end
	return found
end

local function stand()
	local town = folder(folder(workspace, SpaLayout.PLOTS_FOLDER), SpaLayout.RING_NAME)
	local stations = folder(town, TownPropRules.FOLDER)
	local name = TownPropRules.NAME_PREFIX .. "Stall"
	if stations:FindFirstChild(name) == nil then
		local model = Instance.new("Model")
		model.Name = name
		local part = Instance.new("Part")
		part.Position = Vector3.new(60, 1, 60)
		part.Parent = model
		model.PrimaryPart = part
		model.Parent = stations
		table.insert(made, model)
	end
end

-- Stands still for `seconds`; true when the card was up at any look (it goes again by itself).
local function idle(seconds)
	local came = false
	for _ = 1, seconds do
		h.UIShim.advance(1, 0.5)
		Guide.check()
		Stuck.check()
		came = came or StuckPointer.isShown()
	end
	return came
end

-- Something useful, so the card goes and the time starts over.
local function busy()
	h.UI.open("Shop")
	Stuck.check()
	h.UI.closeAll()
end

local function start()
	shown = true
	h.allButtons(true)
	for _, name in
		{
			"hudQuick",
			"guideQuest",
			"guideGo",
			"goalPath",
			"goalVariety",
			"goGone",
			"goTub",
			"arrowGate",
			"tutorialTrail",
			"trailLine",
			"townStall",
			"stallStock",
			"marketFree",
			"spaSupplies",
			"questTen",
			"marketLead",
			"stuckPointer",
			"stuckAfterWash",
			"stuckGo",
		}
	do
		h.flag(name, true)
	end
	h.hud(true)
	h.UI.closeAll()
	h.UI.hideBubble()
	Hints.set(true)
	GuideArrow.point(nil)
	FloorTrail.hide()
	stand()
	StuckPointer.build(player:WaitForChild("PlayerGui"), function() end)
	Stuck.Init({ GuideController = Guide })
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.READY_ATTRIBUTE, nil)
	player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, 0)
	for index, step in GuideRules.TEN do
		if step.id == QUEST then
			player:SetAttribute(GuideRules.AT_ATTRIBUTE, GuideRules.TEN_BASE + index)
		end
	end
	Guide.refresh()
	h.UIShim.advance(1)
end

return {
	scenes = {
		{
			"StuckGo",
			function()
				if workspace.CurrentCamera.ViewportSize.X ~= 844 then
					return
				end
				start()
				-- a press on Go late in the wait: the time starts over
				busy()
				check(not idle(WAIT - 5), "the card came too soon")
				Stuck.guidePressed("go")
				check(not idle(WAIT - 5), "a press on Go did not start the time over")
				-- Go leads to the Market
				Stuck.guidePressed("go")
				Guide.go(QUEST)
				check(Guide.leading(), "Go shows no arrow to the Market")
				check(not idle(WALK), "the card is in front of Go's arrow")
				check(Guide.leading(), "Go's arrow went on the way")
				if LiveFlags.isOn("questLeadLate") then
					return -- (issue 5167) the arrow to the Market is back by itself, so the card rightly stays away
				end
				FloorTrail.hide()
				check(not idle(WAIT - 5), "the card came right after Go's arrow")
				-- another guide's arrow, elsewhere, is not Go's
				FloorTrail.show(Vector3.new(5, 1, 5), TO_DO)
				check(not Guide.leading(), "another guide's arrow counts as Go's")
				check(idle(7), "no card a full wait after Go's arrow")
			end,
		},
	},
	close = function()
		if not shown then
			return
		end
		shown = false
		player:SetAttribute(GuideRules.AT_ATTRIBUTE, nil)
		player:SetAttribute(GuideRules.COUNT_ATTRIBUTE, nil)
		Stuck.Init({})
		StuckPointer.hide()
		FloorTrail.hide()
		GuideArrow.point(nil)
		h.UI.setGuide(nil)
		for index = #made, 1, -1 do
			made[index]:Destroy()
		end
		table.clear(made)
	end,
}
