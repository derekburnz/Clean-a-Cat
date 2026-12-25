--!strict
-- TripTeachController: the first expedition, taught in place (issue 4202, switch tripTeach; Derek 2026-12-23: "add a
-- context tutorial after cat hotel unlocked showing expiditions"). TripTeachRules.step picks the one pointer that is
-- due from what this controller sees; here it is only drawn:
--   * "walk": the floor trail (Spa/FloorTrail, the tutorial's own) from the player's feet to the back door, and once
--     they are through it to the Expedition check-in. It shows for TRAIL_SECONDS, rests, and comes back at most
--     TRAIL_SHOWS times a session for each part (send, collect). It never takes over another guide's trail and only
--     hides one it showed itself.
--   * "easy", "fill", "send", "collect": the yellow guide arrow (UI/GuideArrow) beside that button of the Expeditions
--     board. It takes its turn and place from UI/ArrowRoom, and never takes the arrow from another guide: it points
--     only while the arrow is free or already its own.
-- The first crew's check-in (ExpeditionPaid) saves the mark (ReportBubbleSeen "firstTrip", kept in the save like a
-- shown bubble), and the lesson never shows again. It keeps its own copy of the server's Expeditions state and the
-- player's pets (the events ExpeditionController reads). It opens nothing, presses nothing and decides nothing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BubbleRules = require(Shared:WaitForChild("BubbleRules"))
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local ExpeditionDeskRules = require(Shared:WaitForChild("ExpeditionDeskRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local ExpeditionViewRules = require(Shared:WaitForChild("ExpeditionViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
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

local EVERY = 0.25 -- seconds between looks
local SETTLE = 2 -- seconds the player stands free before the trail starts
local BOX_SECONDS = 5 -- the plot's box is measured again this often (a build changes it)

local player = Players.LocalPlayer
local view: ExpeditionViewRules.View = ExpeditionViewRules.EMPTY
local skew = 0
local pets: { CrateRules.Pet } = {}
local scrub: any = nil
local desks: any = nil
local reported = false

local pointing: GuiObject? = nil -- the button our arrow is beside
local trailTo: Vector3? = nil -- where our trail leads; nil while it is not ours
local trailUntil = 0
local restedAt: number? = nil
local shows: { [string]: number } = { send = 0, collect = 0 }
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
-- measure the Spa pill uses). The trail never starts from the town or a neighbour's spa.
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

local function stopTrail()
	if trailTo ~= nil then
		-- only a trail that is still ours: another guide may have pointed it somewhere since
		if FloorTrail.target() == trailTo then
			FloorTrail.hide()
		end
		trailTo = nil
		restedAt = os.clock()
	end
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

-- Nothing else holds the player: no window or recap, no wash, no cat in the arms, no scene's camera, and no trail of
-- another guide.
local function free(): boolean
	local camera = Workspace.CurrentCamera
	local stage: string? = if scrub then scrub.stage() else nil
	return not UI.busy()
		and not UI.washing()
		and not UI.bubbleShown()
		and player:GetAttribute(CarryRules.ATTRIBUTE) ~= CarryRules.ARMS
		and (stage == nil or stage == "waiting")
		and (camera == nil or camera.CameraType == Enum.CameraType.Custom)
		and (not FloorTrail.isShown() or (trailTo ~= nil and FloorTrail.target() == trailTo))
end

local function walk(now: number)
	local desk, at = deskAt(), rootAt()
	if desk == nil or at == nil or not home(at) then
		stopTrail()
		return
	end
	local part = if next(view.crews) ~= nil then "collect" else "send"
	if trailTo == nil then
		if not TripTeachRules.trailDue(shows[part], restedAt, now) then
			return
		end
		shows[part] += 1
		trailUntil = now + TripTeachRules.TRAIL_SECONDS
	elseif
		now > trailUntil
		or Vector3.new(at.X - desk.X, 0, at.Z - desk.Z).Magnitude <= TripTeachRules.ARRIVE
	then
		stopTrail()
		return
	end
	local door = SpaLayout.spot(ExpansionRules.SPOT)
	local goal = TripTeachRules.goal(door:PointToObjectSpace(at).Z, door:PointToObjectSpace(desk).Z)
	local spot = if goal == "desk" then desk else door.Position
	if trailTo ~= spot or FloorTrail.target() ~= spot then
		FloorTrail.show(spot, {
			can = function(): boolean
				return deskAt() ~= nil and free()
			end,
			done = lessonOver,
		})
		if not FloorTrail.isShown() then
			-- the trail's own switch is off: nothing to lead with, and no show used up
			trailTo = nil
			shows[part] -= 1
			return
		end
		trailTo = spot
	end
end

local function look()
	local now = os.clock()
	local seen = BubbleRules.unpack(player:GetAttribute(BubbleRules.ATTRIBUTE))
	if reported and seen ~= nil then
		seen[TripTeachRules.MARK] = true -- told the server this session; the attribute follows
	end
	local page, canStart = UI.expeditionLook()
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
		window = UI.isOpen(ExpeditionViewRules.WINDOW),
		page = page,
		canStart = canStart,
		free = isFree and (trailTo ~= nil or now - (freeSince or now) >= SETTLE),
	})
	if step == "walk" then
		stopArrow()
		walk(now)
		return
	end
	stopTrail()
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
			task.wait(EVERY)
			look()
		end
	end)
end

return TripTeachController
