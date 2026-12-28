--!nocheck
-- TripStand (issue 4719, switch tripOnce; Derek 2026-12-27: "issue on rejoin where it always points to expedition room
-- this arrow line should never be in the game ... only once on unlock have the yellow arrow pointing to the stand at
-- the end (not the line)"). The real TripTeachController is started fresh in each scene and told what a server tells
-- it. Each scene fails (a script error, which the gate counts) on a miss.
--   TripStandRejoin   a join with the Cat Hotel open and no expedition won: nothing over the check-in and no line, also
--                     on a new server that says "not open" until it has read its switches, and with a crew back
--   TripStandUnlock   the hotel opens in the session: the arrow over the check-in, with no line and no ring; it hides
--                     while the player carries a cat, while a reward pop up is open and until the Main Quest's final
--                     scene (questFinale) has played, and opening the Expeditions window ends it for good
--   TripStandWashed   (issue 4837, switch tripAfterWash) the real ScrubController washes a cat (h.washCat, HireSpot.luau)
--                     with the hotel just open: no arrow during the wash or while the cat leaves, and the arrow after it,
--                     though the tub still says "done". With the switch off it never comes (the bug). One phone size
--   TripStandTime     the player walks past it: it goes by itself after STAND_SECONDS and stays gone
local h = ...

local UIShim = h.UIShim
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."
local SHARED = "ReplicatedStorage.Shared."
local FloorTrail = UIShim.require(CLIENT .. "Spa.FloorTrail")
local BubbleRules = UIShim.require(SHARED .. "BubbleRules")
local CarryRules = UIShim.require(SHARED .. "CarryRules")
local ExpeditionDeskRules = UIShim.require(SHARED .. "ExpeditionDeskRules")
local ExpeditionRules = UIShim.require(SHARED .. "ExpeditionRules")
local HotelRules = UIShim.require(SHARED .. "HotelRules")
local QuestFinaleRules = UIShim.require(SHARED .. "QuestFinaleRules")
local Remotes = UIShim.require(SHARED .. "Remotes")
local SpaLayout = UIShim.require(SHARED .. "SpaLayout")
local TripTeachRules = UIShim.require(SHARED .. "TripTeachRules")

local player = game:GetService("Players").LocalPlayer
local FLAGS = {
	"catHotel",
	"expansionDoor",
	"hotelExpeditions",
	"expeditionBoard",
	"expeditionDesk",
	"tutorialTrail",
	"trailLine",
	"goalArrow",
	"arrowGate",
	"arrowHold",
	"tripOnce",
	"tripAfterWash",
	-- the reward pop up of TripStandUnlock, and it stays until it is tapped
	"rewardPop",
	"toastCards",
	"popsWait",
}

local set = nil -- what one scene put in the world

local function finish()
	if set == nil then
		return
	end
	-- every controller a scene started goes quiet: its hotel is shut again
	UIShim.fire(Remotes.event(ExpeditionRules.STATE_EVENT).OnClientEvent, { open = false })
	FloorTrail.hide()
	player:SetAttribute(BubbleRules.ATTRIBUTE, set.seen)
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, set.slot)
	player:SetAttribute(CarryRules.ATTRIBUTE, set.carry)
	player:SetAttribute(QuestFinaleRules.ATTRIBUTE, nil)
	player.Character = set.character
	for _, made in set.remotes do
		made:Destroy()
	end
	set.body:Destroy()
	set.desk:Destroy()
	if set.madePlots then
		set.plots:Destroy()
	else
		set.plot:Destroy()
	end
	set = nil
end

local function part(name, parent, size, at)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = CFrame.new(at)
	p.Parent = parent
	return p
end

-- The remotes the controller waits for (no server runs here), as the server makes them.
local function remotes()
	local made = {}
	local storage = game:GetService("ReplicatedStorage")
	local folder = storage:FindFirstChild(Remotes.FolderName)
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = Remotes.FolderName
		folder.Parent = storage
		table.insert(made, folder)
	end
	for _, name in
		{
			ExpeditionRules.STATE_EVENT,
			ExpeditionRules.PAID_EVENT,
			"BuildFinished",
			"Pets",
			"ReportBubbleSeen",
		}
	do
		if folder:FindFirstChild(name) == nil then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
			table.insert(made, remote)
		end
	end
	return made
end

-- A spa with the player in it and the check-in at its back, and a controller that has heard nothing yet.
local function start()
	finish()
	h.UI.closeAll()
	h.UI.setWashStage(nil)
	for _, name in FLAGS do
		h.flag(name, true)
	end
	FloorTrail.hide()
	local now = {
		seen = player:GetAttribute(BubbleRules.ATTRIBUTE),
		slot = player:GetAttribute(SpaLayout.SLOT_ATTRIBUTE),
		carry = player:GetAttribute(CarryRules.ATTRIBUTE),
		character = player.Character,
		remotes = remotes(),
	}
	local plots = workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	now.madePlots = plots == nil
	if plots == nil then
		plots = Instance.new("Folder")
		plots.Name = SpaLayout.PLOTS_FOLDER
		plots.Parent = workspace
	end
	now.plots = plots
	now.plot = Instance.new("Model")
	now.plot.Name = "Plot91"
	part("Floor", now.plot, Vector3.new(60, 1, 60), Vector3.new(0, -0.5, 0))
	now.plot.Parent = plots
	now.desk = Instance.new("Model")
	local counter = part("Counter", now.desk, Vector3.new(6, 3, 2), Vector3.new(0, 1.5, -24))
	local spot = Instance.new("Attachment")
	spot.Name = ExpeditionDeskRules.PROMPT_SPOT
	spot.Parent = counter
	now.desk.Parent = workspace
	now.at = spot.WorldPosition
	now.body = Instance.new("Model")
	part("HumanoidRootPart", now.body, Vector3.new(2, 2, 1), Vector3.new(0, 3, 10))
	now.body.Parent = workspace
	set = now
	player.Character = now.body
	player:SetAttribute(SpaLayout.SLOT_ATTRIBUTE, 91)
	player:SetAttribute(CarryRules.ATTRIBUTE, nil)
	player:SetAttribute(BubbleRules.ATTRIBUTE, "")

	local first = UIShim.world.find(CLIENT .. "Controllers.TripTeachController")
	local fresh = first:Clone()
	fresh.Parent = first.Parent
	local controller = UIShim.world.require(fresh)
	fresh.Parent = nil
	-- with the wash h.washCat hands it, or none; the check-in is there in this scene only, so the controller of a scene
	-- before (it hears the same server) draws nothing in a later one
	local function init(controllers)
		controller.Init({
			ScrubController = controllers.ScrubController,
			ExpeditionDeskController = {
				desk = function()
					return if set == now then now.desk else nil
				end,
			},
		})
	end
	init({})
	-- a Start that waits for something would park the scene, and a parked scene fails nothing
	local up = false
	task.spawn(function()
		controller.Start()
		up = true
	end)
	if not up then
		error("TripStand scene: the controller did not start", 0)
	end
	UIShim.fire(Remotes.event("Pets").OnClientEvent, {
		{ id = 1, kind = "Clover", star = 1 },
		{ id = 2, kind = "Ghost", star = 1 },
	})
	return { Init = init }
end

local function tell(open, crews)
	UIShim.fire(
		Remotes.event(ExpeditionRules.STATE_EVENT).OnClientEvent,
		{ open = open, wins = {}, crews = crews or {}, now = os.time() }
	)
end

local function built(id)
	UIShim.fire(Remotes.event("BuildFinished").OnClientEvent, id)
end

local function drawn(name)
	return workspace:FindFirstChild(name) ~= nil
end

-- nothing of ours for `seconds`, looked at twice a second
local function nothing(seconds, why)
	for _ = 1, seconds * 2 do
		UIShim.advance(0.5)
		if FloorTrail.target() ~= nil or drawn("PH_TutorialLine") or drawn("PH_TutorialTrail") then
			error(`TripStand scene: a pointer to the check-in {why}`, 0)
		end
	end
end

local function arrowOnly()
	local folder = workspace:FindFirstChild("PH_TutorialSpot")
	if FloorTrail.target() ~= set.at or folder == nil then
		error("TripStand scene: no arrow over the check-in after the unlock", 0)
	end
	if not folder:FindFirstChild("Arrow", true).Enabled then
		error("TripStand scene: the arrow over the check-in is hidden", 0)
	end
	if drawn("PH_TutorialLine") or drawn("PH_TutorialTrail") then
		error("TripStand scene: a line on the floor", 0)
	end
	if folder:FindFirstChild("Ring").Transparency < 1 then
		error("TripStand scene: a ring on the floor", 0)
	end
end

return {
	scenes = {
		{
			"TripStandRejoin",
			function()
				start()
				tell(true)
				nothing(8, "on a rejoin")
				start()
				tell(false)
				UIShim.advance(1)
				tell(true)
				nothing(8, "on a rejoin to a new server")
				start()
				local t = os.time()
				tell(
					true,
					{ ["1"] = { key = "easy", pets = { 1 }, startAt = t - 700, endsAt = t - 100 } }
				)
				nothing(8, "with a crew back")
				finish()
			end,
		},
		{
			"TripStandUnlock",
			function()
				start()
				tell(false)
				built("ThirdTub")
				nothing(3, "before the hotel is open")
				built(HotelRules.ID)
				tell(true)
				UIShim.advance(4)
				arrowOnly()
				player:SetAttribute(CarryRules.ATTRIBUTE, CarryRules.ARMS)
				nothing(2, "with a cat in the arms")
				player:SetAttribute(CarryRules.ATTRIBUTE, nil)
				player:SetAttribute(BubbleRules.ATTRIBUTE, TripTeachRules.STAND_MARK) -- the save has it by now
				UIShim.advance(4)
				arrowOnly()
				-- (issue 4761, seen in Studio) a reward pop up left open: the arrow waits behind it and keeps its time
				h.UI.toast(QuestFinaleRules.prize(), "info", QuestFinaleRules.icon())
				UIShim.advance(1)
				if not h.UI.popShown() then
					error("TripStand scene: the reward pop up did not open", 0)
				end
				nothing(2, "behind a reward pop up")
				h.UI.closePop()
				UIShim.advance(4)
				arrowOnly()
				player:SetAttribute(QuestFinaleRules.ATTRIBUTE, true)
				nothing(2, "before the Main Quest's final scene")
				player:SetAttribute(QuestFinaleRules.ATTRIBUTE, nil)
				UIShim.advance(4)
				arrowOnly()
				h.UI.open("Expeditions")
				UIShim.advance(1)
				h.UI.closeAll()
				nothing(8, "after the window opened")
				finish()
			end,
		},
		{
			"TripStandWashed",
			function()
				local controller = start()
				set.remotes = {} -- the wash's controller listens to them from here on: they stay, as h.washCat's do
				tell(false)
				built(HotelRules.ID)
				tell(true)
				UIShim.advance(4)
				arrowOnly()
				h.washCat(controller, function(moment)
					if moment == "leaving" then
						nothing(2.5, "while the washed cat leaves")
					elseif moment == "done" then
						h.flag("tripAfterWash", false)
						nothing(4, "with the switch off")
						h.flag("tripAfterWash", true)
						UIShim.advance(4)
						arrowOnly()
					else
						nothing(3, `with a cat in the tub ({moment})`)
					end
				end)
				finish()
			end,
		},
		{
			"TripStandTime",
			function()
				start()
				tell(false)
				built(HotelRules.ID)
				tell(true)
				UIShim.advance(4)
				arrowOnly()
				UIShim.advance(TripTeachRules.STAND_SECONDS)
				nothing(8, "after its time")
				finish()
			end,
		},
	},
	close = finish,
}
