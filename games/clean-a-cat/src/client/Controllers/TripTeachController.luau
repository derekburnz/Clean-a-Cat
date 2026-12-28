--!strict
-- TripTeachController: the first expedition, taught in place (issue 4202, switch tripOnce; Derek 2026-12-23: "add a
-- context tutorial after cat hotel unlocked showing expiditions"). TripTeachRules.step picks the one pointer that is
-- due from what this controller sees; here it is only drawn:
--   * "stand": the yellow arrow over the Expedition check-in (Spa/FloorTrail's spot arrow, with no line on the floor),
--     once, in the session that opens the hotel: STAND_SECONDS in all, or until the Expeditions window opens. The save
--     keeps that it showed (ReportBubbleSeen "tripStand"), and a rejoin never brings it back (switch tripOnce, issue
--     4719). It never takes over another guide's trail and only hides what it showed itself.
--   * "easy", "fill", "send", "collect": the yellow guide arrow (UI/GuideArrow) beside that button of the Expeditions
--     board. It takes its turn and place from UI/ArrowRoom, and never takes the arrow from another guide: it points
--     only while the arrow is free or already its own.
-- The first crew's check-in (ExpeditionPaid) saves the mark (ReportBubbleSeen "firstTrip", kept in the save like a
-- shown bubble), and the lesson never shows again. It keeps its own copy of the server's Expeditions state and the
-- player's pets (the events ExpeditionController reads). It opens nothing, presses nothing and decides nothing.
-- (switch tripAfterWash, issue 4837) The arrow over the check-in waits only while a wash is under way or the washed cat
-- leaves (HireSpotRules.washing). Without it a finished wash counts as one until the next cat sits down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpeditionDeskRules = require(Shared:WaitForChild("ExpeditionDeskRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local HireSpotRules = require(Shared:WaitForChild("HireSpotRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local QuestFinaleRules = require(Shared:WaitForChild("QuestFinaleRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))
local TripTeachRules = require(Shared:WaitForChild("TripTeachRules"))

local Client = script.Parent.Parent
local FloorTrail = require(Client:WaitForChild("Spa"):WaitForChild("FloorTrail"))
local GuideArrow = require(Client:WaitForChild("UI"):WaitForChild("GuideArrow"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local UI = require(Client:WaitForChild("UI"))

local TripTeachController = {}

local AFTER_FLAG = "tripAfterWash" -- (issue 4837) the arrow comes after a wash too, not only at an empty tub
local EVERY = 0.25 -- seconds between looks
local SETTLE = 2 -- seconds the player stands free before the arrow over the check-in shows
local BOX_SECONDS = 5 -- the plot's box is measured again this often (a build changes it)

local player = Players.LocalPlayer
local view: ExpeditionViewRules.View = ExpeditionViewRules.EMPTY
local skew = 0
local pets: { CrateRules.Pet } = {}
local scrub: any = nil
local desks: any = nil
local reported = false

local pointing: GuiObject? = nil -- the button our arrow is beside
local opened = false -- the Cat Hotel's build was finished in this session
local standAt: Vector3? = nil -- where our arrow over the check-in is; nil while there is none
local standStarted = false -- it has shown in this session
local standEnded = false -- the player opened the window after it did
local standShown = 0 -- seconds it has shown
local freeSince: number? = nil
local box: { at: number, plot: Model, frame: CFrame, size: Vector3 }? = nil

local function cleanPets(raw: unknown): { CrateRules.Pet }
	local out: { CrateRules.Pet } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, entry in raw :: { any } do
		if
			type(entry) == "table"
			and type(entry.id) == "number"
			and type(entry.kind) == "string"
		then
			table.insert(out, {
				id = entry.id,
				kind = entry.kind,
				star = if type(entry.star) == "number" then entry.star else 1,
				slot = if type(entry.slot) == "string" then entry.slot else nil,
			})
		end
	end
	return out
end

local function rootAt(): Vector3?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then (root :: BasePart).Position else nil
end

-- The check-in's prompt spot on the player's own plot (the middle of its half ring), or nil.
local function deskAt(): Vector3?
	local desk: Model? = if desks then desks.desk() else nil
	local spot = if desk then desk:FindFirstChild(ExpeditionDeskRules.PROMPT_SPOT, true) else nil
	if spot and spot:IsA("Attachment") then
		return (spot :: Attachment).WorldPosition
	end
	return if desk then desk:GetPivot().Position else nil
end

-- Whether `at` is at the player's own spa: inside its plot's box or within HOME_GAP of it (TownMapRules.homeGap, the
-- measure the Spa pill uses). The arrow never shows from the town or a neighbour's spa.
local function home(at: Vector3): boolean
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if plot == nil then
		return false
	end
	local now = os.clock()
	local known = box
	if known == nil or known.plot ~= plot or now - known.at > BOX_SECONDS then
		local frame, size = plot:GetBoundingBox()
		known = { at = now, plot = plot, frame = frame, size = size }
		box = known
	end
	local measured = known :: { at: number, plot: Model, frame: CFrame, size: Vector3 }
	return TownMapRules.homeGap(measured.frame:PointToObjectSpace(at), measured.size)
		<= TripTeachRules.HOME_GAP
end

-- The first expedition's lesson is over, or switched off.
local function lessonOver(): boolean
	local seen = BubbleRules.unpack(player:GetAttribute(BubbleRules.ATTRIBUTE))
	return reported
		or not TripTeachRules.on(LiveFlags.isOn)
		or (seen ~= nil and seen[TripTeachRules.MARK] == true)
end

local function stopStand()
	-- only an arrow that is still ours: another guide may have pointed it somewhere since
	if standAt ~= nil and FloorTrail.target() == standAt then
		FloorTrail.hide()
	end
	standAt = nil
end

local function stopArrow()
	local lit = pointing
	if lit ~= nil then
		if GuideArrow.pointed() == lit then
			GuideArrow.clear("trip")
		end
		pointing = nil
	end
end

-- Whether the tub's cat is being washed or is on its way out.
local function washing(): boolean
	if scrub == nil then
		return false
	end
	local stage: string? = scrub.stage()
	if LiveFlags.isOn(AFTER_FLAG) then
		return HireSpotRules.washing(stage, scrub.leaving())
	end
	return stage ~= nil and stage ~= "waiting"
end

-- Nothing else holds the player: no window or recap, no wash, no cat in the arms, no scene's camera, and no trail of
-- another guide.
local function free(): boolean
	local camera = Workspace.CurrentCamera
	return not UI.busy()
		and not UI.popShown() -- a reward pop up, which would lie over the arrow while its seconds run
		and UI.popsHeld() == 0 -- nor one that is about to come (after the final scene)
		and not UI.washing()
		and not UI.bubbleShown()
		and player:GetAttribute(CarryRules.ATTRIBUTE) ~= CarryRules.ARMS
		and not washing()
		and player:GetAttribute(QuestFinaleRules.ATTRIBUTE) ~= true -- the Main Quest's final scene comes first
		and (camera == nil or camera.CameraType == Enum.CameraType.Custom)
		and (not FloorTrail.isShown() or (standAt ~= nil and FloorTrail.target() == standAt))
end

-- The arrow over the check-in, `dt` seconds after the last look.
local function stand(dt: number)
	local desk, at = deskAt(), rootAt()
	if desk == nil or at == nil or not home(at) then
		stopStand()
		return
	end
	if standAt == desk and FloorTrail.target() == desk then
		standShown += dt
		return
	end
	FloorTrail.show(desk, {
		can = function(): boolean
			return deskAt() ~= nil and free()
		end,
		done = function(): boolean
			return lessonOver() or UI.isOpen(ExpeditionViewRules.WINDOW)
		end,
	}, nil, nil, true)
	if FloorTrail.target() ~= desk then
		standAt = nil -- the arrow's own switch is off: nothing showed
		return
	end
	standAt = desk
	if not standStarted then
		standStarted = true
		Remotes.event("ReportBubbleSeen"):FireServer(TripTeachRules.STAND_MARK)
	end
end

local function look(dt: number)
	local now = os.clock()
	local seen = BubbleRules.unpack(player:GetAttribute(BubbleRules.ATTRIBUTE))
	if reported and seen ~= nil then
		seen[TripTeachRules.MARK] = true -- told the server this session; the attribute follows
	end
	local page, canStart = UI.expeditionLook()
	local window = UI.isOpen(ExpeditionViewRules.WINDOW)
	if window and standStarted then
		standEnded = true
	end
	local isFree = free()
	if not isFree then
		freeSince = nil
	elseif freeSince == nil then
		freeSince = now
	end
	local step = TripTeachRules.step({
		on = TripTeachRules.on(LiveFlags.isOn),
		hints = Hints.shown(),
		seen = seen,
		view = view,
		pets = pets,
		now = os.time() + skew,
		window = window,
		page = page,
		canStart = canStart,
		stand = TripTeachRules.standDue(opened, seen, standStarted, standEnded, standShown),
		free = isFree and (standAt ~= nil or now - (freeSince or now) >= SETTLE),
	})
	if step == "stand" then
		stopArrow()
		stand(dt)
		return
	end
	stopStand()
	local lit = if step == "none" then nil else UI.expeditionPiece(step)
	if lit == nil then
		stopArrow()
		return
	end
	local held = GuideArrow.pointed()
	if held ~= nil and held ~= pointing then
		-- another guide's arrow: one at a time, and theirs was first
		pointing = nil
		return
	end
	pointing = lit
	GuideArrow.point(lit, "trip", {
		can = function(): boolean
			return UI.expeditionPiece(step) == lit
		end,
		done = lessonOver,
	})
end

function TripTeachController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
	desks = controllers.ExpeditionDeskController
end

function TripTeachController.Start()
	Remotes.event(ExpeditionRules.STATE_EVENT).OnClientEvent:Connect(function(raw: unknown)
		view = ExpeditionViewRules.clean(raw)
		if view.now > 0 then
			skew = view.now - os.time()
		end
	end)
	Remotes.event("BuildFinished").OnClientEvent:Connect(function(id: unknown)
		if id == HotelRules.ID then
			opened = true
		end
	end)
	Remotes.event("Pets").OnClientEvent:Connect(function(raw: unknown)
		pets = cleanPets(raw)
	end)
	-- a crew checked in: the result page shows what came back, and the lesson is over for this save
	Remotes.event(ExpeditionRules.PAID_EVENT).OnClientEvent:Connect(function()
		if reported or not TripTeachRules.on(LiveFlags.isOn) then
			return
		end
		local seen = BubbleRules.unpack(player:GetAttribute(BubbleRules.ATTRIBUTE))
		if seen ~= nil and not seen[TripTeachRules.MARK] then
			reported = true
			Remotes.event("ReportBubbleSeen"):FireServer(TripTeachRules.MARK)
		end
	end)
	task.spawn(function()
		while true do
			look(task.wait(EVERY))
		end
	end)
end

return TripTeachController
