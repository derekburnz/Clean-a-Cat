--!strict
-- WorkerService: the spa's helpers Jo and Sam (WorkerRules, issue 509), and Lou, who comes with his game pass
-- (PassService.changed, issue 518) and then works exactly like them. One
-- purchase hires a worker with their own station on the back wall of the player's plot. Every few seconds an idle
-- worker takes a waiting customer's cat from the line by the mode the player set, sits it in their tub, and washes it
-- for WorkerRules.washSeconds (longer the dirtier). The cat carries the attribute WorkerProgress, 0 to 1, which
-- Motion-FX's WorkerBar draws over it; at 1 the clean cat shows for a moment, goes home, and the worker pays their
-- share into the player's coins. Everything is drawn by the server in the owner's plot, so the whole street sees it.
-- Before a worker is hired their spot holds the build pad with their name and price; the client puts the prompts on
-- it (WorkerController). The server checks the switch, the save, the coins and the distance; the client only asks.
-- Behind the LiveFlags switch `workers` (and `scrubPrototype` and `customers`), off by default.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HelperFetchRules = require(Shared:WaitForChild("HelperFetchRules"))
local HelperLookRules = require(Shared:WaitForChild("HelperLookRules"))
local HelperReachRules = require(Shared:WaitForChild("HelperReachRules"))
local HelperReturnRules = require(Shared:WaitForChild("HelperReturnRules"))
local HelperViewRules = require(Shared:WaitForChild("HelperViewRules"))
local IdleRules = require(Shared:WaitForChild("IdleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MenuRules = require(Shared:WaitForChild("MenuRules"))
local Passes = require(Shared:WaitForChild("Passes"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local RecapHireRules = require(Shared:WaitForChild("RecapHireRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WaitAreaRules = require(Shared:WaitForChild("WaitAreaRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local IndexService = require(script.Parent:WaitForChild("IndexService"))
local LikeAskService = require(script.Parent:WaitForChild("LikeAskService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassService = require(script.Parent:WaitForChild("PassService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local StaffNameService = require(script.Parent:WaitForChild("StaffNameService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local FLAG = WorkerRules.FLAG
local NEEDS = { "scrubPrototype", "customers" } -- the line workers take from
local STATION_ASSET = "CleanACat_Station_Tub"
local CAT_SCALE = 1.5 -- as the player's tub (ScrubController)
local STAFF_OFFSET = CFrame.new(-2.6, 0, 0.4) * CFrame.Angles(0, math.rad(-70), 0) -- beside the tub, facing it
local LABEL_COLOR = Color3.fromRGB(90, 70, 110)
local TICK_SECONDS = 1
local HELPER_WAIT_FLAG = "helperWait" -- (issue 2893) told to the owner's device: SpaService.takeForWorker
local REST_SECONDS = 3 -- between one cat and the next, so a worker does not snatch the line's new customer at once

local WorkerService = {}

-- Fired with the owner when one of their helpers finishes a cat (the guide quest counts it, GuideService).
WorkerService.washed = (require(Shared:WaitForChild("Signal")) :: any).new()

type Job = {
	kind: string,
	dirt: number,
	level: number,
	started: number, -- os.clock()
	seconds: number,
	cat: Model?,
	done: boolean,
	fetching: boolean, -- (helperFetch) the helper is still walking the cat to their stand
	pickAt: Vector3?, -- (helperFetch) where the cat was picked up, where the helper carries it back to
	-- (switch helperReach, issues 4194 and 4195) SpaService's claim on the cat while the helper is still on the way
	-- to it: nothing is taken until they reach it. Nil once it is taken, and for a job begun the old way.
	claim: unknown?,
}

local jobs: { [Player]: { [string]: Job } } = {}
local restUntil: { [Player]: { [string]: number } } = {}
local warned: { [string]: boolean } = {}
-- (switch helperHandOver, issue 3344) per helper: the waiting place their customer took, as the owner's device reports
-- it (ReportHelperOwnerSeat), and the walk seconds owed to their next wash for the longer walk to the lobby
local ownerSpots: { [Player]: { [string]: number } } = {}
local owedWalk: { [Player]: { [string]: number } } = {}

local function isOn(): boolean
	if not LiveFlags.isOn(FLAG) then
		return false
	end
	for _, flag in NEEDS do
		if not LiveFlags.isOn(flag) then
			return false
		end
	end
	return true
end

local function asset(name: string): Model?
	AssetStashService.need(name) -- (catStash) a stashed cat comes back into Assets before it is drawn
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	if found and found:IsA("Model") then
		return found :: Model
	end
	if not warned[name] then
		warned[name] = true
		warn(`[WorkerService] {name} is missing from ReplicatedStorage.Assets`)
	end
	return nil
end

-- A copy of hired worker `id`'s staff model, always named CleanACat_NPC_Staff_<id> so every effect finds it. With
-- helperLooks on it is their saved look (any look stands in for any helper) with the parts of the model's own smock
-- colour in their saved smock colour; a look missing from Assets falls back to their own.
local function dress(worker: any, id: string): Model?
	local on = LiveFlags.isOn(HelperLookRules.FLAG)
	local look = HelperLookRules.lookOf(worker, id, on)
	local staff = (if look ~= id then asset(HelperLookRules.assetOf(look)) else nil)
		or asset(HelperLookRules.assetOf(id))
	if staff == nil then
		return nil
	end
	local copy = staff:Clone() :: Model
	copy.Name = HelperLookRules.assetOf(id)
	local smock = HelperLookRules.smockOf(worker, on)
	local own = copy:GetAttribute(HelperLookRules.SMOCK_ATTRIBUTE_ON_MODEL)
	if smock ~= HelperLookRules.DEFAULT_SMOCK and typeof(own) == "Color3" then
		local color = HelperLookRules.color(smock)
		for _, part in copy:GetDescendants() do
			if part:IsA("BasePart") and HelperLookRules.same((part :: BasePart).Color, own) then
				(part :: BasePart).Color = color
			end
		end
	end
	return copy
end

-- (switch helperFetch) The model a helper carries a cat of `kind` as: its held loaf under loafCarry (issue 1138)
-- when Assets has one, else its sitting body; dirty on the fetch, clean on the walk back.
local function carriedName(kind: string, clean: boolean): string
	AssetStashService.need(kind) -- (catStash) every client draws it from Assets
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local name = CarryRules.helperModelName(kind, clean, function(wanted: string): boolean
		return assets ~= nil and assets:FindFirstChild(wanted) ~= nil
	end, LiveFlags.isOn(CarryRules.LOAF_FLAG))
	return name
end

local function anchorAll(model: Model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local p = part :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
		elseif part:IsA("Script") or part:IsA("LocalScript") then
			part:Destroy()
		end
	end
end

local function folderOf(player: Player, make: boolean): Folder?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if plot == nil then
		return nil
	end
	local found = plot:FindFirstChild(WorkerRules.FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	if not make then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = WorkerRules.FOLDER
	folder.Parent = plot
	return folder
end

-- A name and a second line on the pad's Screen part's front, as StationService labels its pads.
local function label(pad: Model, title: string, line: string)
	local screen = pad:FindFirstChild("Screen", true)
	if screen == nil or not screen:IsA("BasePart") then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = LABEL_COLOR
	text.Text = `{title}\n{line}`
	text.Parent = gui
	gui.Parent = screen
end

local function clearCat(job: Job)
	local cat = job.cat
	job.cat = nil
	if cat then
		local id = cat:GetAttribute(WorkerRules.WORKER_ATTRIBUTE)
		local staff = if cat.Parent and type(id) == "string"
			then cat.Parent:FindFirstChild(`CleanACat_NPC_Staff_{id}`)
			else nil
		if staff then
			staff:SetAttribute(WorkerRules.WASHING_ATTRIBUTE, false)
		end
		cat:Destroy()
	end
end

-- The cat model in the worker's tub: the dirty one (trimmed to its level) while washing, the clean one when done.
local function seatCat(player: Player, id: string, job: Job, clean: boolean)
	clearCat(job)
	local folder = folderOf(player, false)
	local station = if folder then folder:FindFirstChild(id) else nil
	if station == nil or not station:IsA("Model") then
		return
	end
	local name = if clean
		then `CleanACat_Cat_{job.kind}_Sit`
		else `CleanACat_Cat_{job.kind}_Dirty_Sit`
	local template = asset(name)
	if template == nil then
		return
	end
	local cat = template:Clone() :: Model
	cat.Name = `WorkerCat_{id}`
	if not clean then
		for _, piece in cat:GetDescendants() do
			if
				piece:IsA("Model")
				and not DirtRules.keeps(DirtRules.pieceLevel(piece), job.dirt)
			then
				piece:Destroy()
			end
		end
	end
	anchorAll(cat)
	local scale = station:GetAttribute("CatScale")
	cat:ScaleTo(if type(scale) == "number" and scale > 0 then scale else CAT_SCALE)
	local seat = station:FindFirstChild("CatSeat", true)
	local at = if seat and seat:IsA("Attachment")
		then (seat :: Attachment).WorldCFrame
		else (station :: Model):GetPivot() * CFrame.new(0, 1.5, 0)
	cat:PivotTo(at)
	-- set before it is parented: WorkerBar looks for the Cat attribute when the model is added (Review-QA)
	cat:SetAttribute("Cat", job.kind)
	cat:SetAttribute(DirtRules.ATTRIBUTE, job.dirt)
	cat:SetAttribute(WorkerRules.WORKER_ATTRIBUTE, id)
	cat:SetAttribute(WorkerRules.PROGRESS_ATTRIBUTE, if clean then 1 else 0)
	-- (switch catIdles) a clean cat waits on the stand to be fetched; a dirty one is being washed (issue 1139)
	IdleRules.mark(cat, if clean then "stand" else nil, LiveFlags.isOn(IdleRules.FLAG))
	cat.Parent = station
	job.cat = cat
	-- the worker reaches and scrubs while this is true (Motion-FX's staff motion, PR 563)
	local staff = station:FindFirstChild(`CleanACat_NPC_Staff_{id}`)
	if staff then
		staff:SetAttribute(WorkerRules.WASHING_ATTRIBUTE, not clean)
	end
end

-- Where the worker stands at their station: the wash stand's WorkerSpot on the floor, upright and facing the cat's
-- seat; beside the plain tub when the stand has no WorkerSpot.
local function staffSpot(station: Model, spot: CFrame): CFrame
	local at = station:FindFirstChild("WorkerSpot", true)
	local seat = station:FindFirstChild("CatSeat", true)
	if at and at:IsA("Attachment") then
		local from = (at :: Attachment).WorldPosition
		local to = if seat and seat:IsA("Attachment")
			then (seat :: Attachment).WorldPosition
			else spot.Position
		local flat = Vector3.new(to.X, from.Y, to.Z)
		if (flat - from).Magnitude < 0.01 then
			return CFrame.new(from) * spot.Rotation
		end
		return CFrame.lookAt(from, flat)
	end
	return spot * STAFF_OFFSET
end

-- (issue 2844) Plot `slot`'s frame where it stands now: its pivot, turned on the town ring.
local function frameFor(slot: number): HelperFetchRules.Frame
	local pivot, yaw = SpaLayout.slotPose(slot, SpaLayout.ring())
	return { pivot = pivot, yaw = yaw }
end

-- (switch helperFetch, issue 884) The aisles of `player`'s big spa for a helper's walk, or nil on the small one (the
-- walk is then a straight line to the door line).
local function aisleFor(player: Player): HelperFetchRules.Aisle?
	local slot = SpaLayout.slotOf(player)
	if slot == nil or not SpaLayout.big() or not SpaLayout.onPlot(player) then
		return nil
	end
	local counterCat = SpaLayout.counterSpot(CounterRules.CAT_SPOT_PREFIX, 1, slot)
	if counterCat == nil then
		return nil
	end
	-- (issue 2844) in the plot's own frame: on the town ring the plots are turned
	local frame = frameFor(slot)
	return HelperFetchRules.aisle(
		HelperFetchRules.toPlot(
			frame,
			SpaLayout.slotSpot(WorkerRules.WORKERS.Jo.spot, slot).Position
		),
		HelperFetchRules.toPlot(frame, SpaLayout.slotSpot("SpotTub", slot).Position),
		HelperFetchRules.toPlot(frame, SpaLayout.slotSpot("SpotStation4", slot).Position),
		HelperFetchRules.toPlot(frame, counterCat.Position)
	)
end

-- (switch helperFetch, issue 884) The helper `id` sets off on a walk to `to` and back (HelperFetchRules): marks their
-- staff model for every client, keeps `held` (the cat left on the counter) there until the pick up, and returns the
-- seconds until they are back at the stand and until the pick up (or set down), or 0 when there is no staff model to
-- walk. (helperHandOver) With `owner` the walk goes to the customer waiting there instead, round the counter's end;
-- the third value is then the seconds the plain walk to `to` would have taken (else the same as the first).
local function walkHelper(
	player: Player,
	id: string,
	way: string,
	catName: string,
	to: Vector3,
	held: Model?,
	dirt: number?,
	owner: Vector3?
): (number, number, number)
	local folder = folderOf(player, false)
	local station = if folder then folder:FindFirstChild(id) else nil
	local staff = if station then station:FindFirstChild(`CleanACat_NPC_Staff_{id}`) else nil
	if station == nil or staff == nil or not staff:IsA("Model") then
		if held then
			held:Destroy()
		end
		return 0, 0, 0
	end
	local from = (staff :: Model):GetPivot().Position
	local slot = SpaLayout.slotOf(player)
	local via, stop =
		HelperFetchRules.routeOn(if slot then frameFor(slot) else nil, from, to, aisleFor(player))
	local plain = HelperFetchRules.totalSeconds(from, stop, via)
	if owner and slot then
		via, stop = HelperReturnRules.routeOn(frameFor(slot), from, owner, aisleFor(player))
	end
	staff:SetAttribute(HelperFetchRules.FROM_ATTRIBUTE, from)
	staff:SetAttribute(HelperFetchRules.TO_ATTRIBUTE, stop)
	staff:SetAttribute(HelperFetchRules.PATH_ATTRIBUTE, HelperFetchRules.encode(via))
	staff:SetAttribute(HelperFetchRules.CAT_ATTRIBUTE, catName)
	staff:SetAttribute(HelperFetchRules.WAY_ATTRIBUTE, way)
	-- (switch heldDirt, issue 1153) the fetched cat's own dirt level, so every game trims the held copy to it
	staff:SetAttribute(
		HelperFetchRules.DIRT_ATTRIBUTE,
		if dirt and LiveFlags.isOn(CarryRules.DIRT_FLAG) then DirtRules.levelOf(dirt) else nil
	)
	staff:SetAttribute(HelperFetchRules.AT_ATTRIBUTE, Workspace:GetServerTimeNow())
	if held then
		held.Name = HelperFetchRules.HELD_NAME
		held.Parent = station
		task.delay(HelperFetchRules.pickAt(from, stop, via), function()
			if held.Parent then
				held:Destroy()
			end
		end)
	end
	return HelperFetchRules.totalSeconds(from, stop, via),
		HelperFetchRules.pickAt(from, stop, via),
		plain
end

-- (switch helperHandOver, issue 3344) Where the customer waiting for helper `id`'s cat stands, worked out on the server
-- from the waiting place their owner's device reported, or nil when none waits or there is no walk-in waiting area.
local function waitingOwner(player: Player, id: string): Vector3?
	local spots = ownerSpots[player]
	local spot = if spots then spots[id] else nil
	local slot = SpaLayout.slotOf(player)
	if
		spot == nil
		or slot == nil
		or not LiveFlags.isOn(WaitAreaRules.FLAG)
		or not SpaLayout.inside()
		or not SpaLayout.onPlot(player)
		or aisleFor(player) == nil
	then
		return nil
	end
	local spotAt = SpaLayout.spot(WaitAreaRules.spotName(spot, true), player).Position
	local seats: { Vector3 }, facing: CFrame? = {}, nil
	if LiveFlags.isOn(WaitAreaRules.SEATS_FLAG) then
		local plot = SpaLayout.plotModel(slot)
		seats, facing = HelperReturnRules.seatsIn(
			if plot then plot:FindFirstChild(CatalogueRules.FOLDER) else nil
		)
	end
	return HelperReturnRules.ownerAt(
		spot,
		spotAt,
		seats,
		if facing then facing.LookVector else nil,
		LiveFlags.isOn(WaitAreaRules.APART_FLAG)
	)
end

-- (switch helperHandOver) The owner's device says which waiting place the customer of helper `id` took: 1 and up,
-- or 0 when they stopped waiting. Cosmetic routing only: the server works the place out itself and pays as before.
local function onOwnerSeat(player: Player, rawId: unknown, rawSpot: unknown)
	if not LiveFlags.isOn(HelperReturnRules.FLAG) then
		return
	end
	local id = Guard.oneOf(rawId, WorkerRules.IDS)
	local spot = HelperReturnRules.spotOf(rawSpot)
	local save = DataService.get(player)
	if id == nil or spot == nil or save == nil or save.workers[id] == nil then
		return
	end
	local spots: { [string]: number } = ownerSpots[player] or {}
	ownerSpots[player] = spots
	if spot > 0 then
		spots[id] = spot
	else
		spots[id] = nil
	end
end

-- Draws the player's worker stations and pads. A job in progress keeps going; its cat is seated again.
function WorkerService.refresh(player: Player)
	local old = folderOf(player, false)
	if old then
		old:Destroy()
	end
	local save = DataService.get(player)
	local slot = SpaLayout.slotOf(player)
	if not isOn() or save == nil or slot == nil then
		return
	end
	local folder = folderOf(player, true)
	if folder == nil then
		return
	end
	for _, id in WorkerRules.IDS do
		local info = WorkerRules.WORKERS[id]
		local hired = save.workers[id] ~= nil
		if not hired and info.pass then
			continue -- Lou comes with his pass, never as a pad
		end
		if not hired and MenuRules.helpers(LiveFlags.isOn) then
			continue -- menuOnly: hired from the Helpers window, no pad (issue 1033)
		end
		local spot = SpaLayout.slotSpot(info.spot, slot)
		-- a hired worker's own wash stand (Model-Agent's), or the plain tub until it is in the game
		local template = if hired
			then (asset(info.stand) or asset(STATION_ASSET))
			else asset(SpaLayout.PAD_ASSET)
		if template == nil then
			continue
		end
		local station = template:Clone() :: Model
		station.Name = id
		station:SetAttribute(WorkerRules.WORKER_ATTRIBUTE, id)
		station:SetAttribute("Hired", hired)
		station:PivotTo(spot)
		anchorAll(station)
		if hired then
			local copy = dress(save.workers[id], id)
			if copy then
				anchorAll(copy)
				copy:PivotTo(staffSpot(station, spot))
				copy:SetAttribute(WorkerRules.WASHING_ATTRIBUTE, false)
				copy.Parent = station
			end
		else
			label(station, `Hire {info.name}`, `{WorkerRules.priceOf(id, LiveFlags.isOn)} coins`)
		end
		station.Parent = folder
	end
	local running: { [string]: Job } = jobs[player] or {}
	for id, job in running do
		if not job.fetching then
			seatCat(player, id, job, job.done)
		end
	end
end

local function stands(player: Player, id: string): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	local spot = SpaLayout.spot(WorkerRules.WORKERS[id].spot, player)
	return ((root :: BasePart).Position - spot.Position).Magnitude <= WorkerRules.SERVER_REACH
end

-- The worker id and the save for a request, or nil. Hiring needs the player at the pad; the mode and the level come
-- from the Helpers window on the HUD as well (tuning worker.windowFromHud), so they skip the distance check. With
-- menuOnly there is no pad and the hire comes from the Helpers window too, so it skips the check as well.
local function forRequest(player: Player, rawId: unknown, atStation: boolean): (string?, any)
	if not isOn() then
		return nil, nil
	end
	local id = Guard.oneOf(rawId, WorkerRules.IDS)
	local save = DataService.get(player)
	if id == nil or save == nil or (atStation and not stands(player, id)) then
		return nil, nil
	end
	return id, save
end

-- The player's workers on Player attributes, for the station prompts and the Helpers window (WorkerRules.shown).
local function showWorkers(player: Player, save: any)
	for _, attribute in WorkerRules.shown(save) do
		player:SetAttribute(attribute.name, attribute.value)
	end
	-- (helperLooks) the look and smock each hired helper shows, for the look card
	local on = LiveFlags.isOn(HelperLookRules.FLAG)
	for _, id in WorkerRules.IDS do
		local worker = save.workers[id]
		player:SetAttribute(
			HelperLookRules.LOOK_ATTRIBUTE .. id,
			if worker then HelperLookRules.lookOf(worker, id, on) else nil
		)
		player:SetAttribute(
			HelperLookRules.SMOCK_ATTRIBUTE .. id,
			if worker then HelperLookRules.smockOf(worker, on) else nil
		)
	end
end

-- (helperLooks, issue 1747) A pick from the look card: names on the lists only, for a hired helper.
local function onLook(player: Player, rawId: unknown, rawLook: unknown, rawSmock: unknown)
	if not LiveFlags.isOn(HelperLookRules.FLAG) then
		return
	end
	local id, save = forRequest(player, rawId, false)
	local worker: any = if id then save.workers[id] else nil
	local look, smock = HelperLookRules.cleanLook(rawLook), HelperLookRules.cleanSmock(rawSmock)
	if id == nil or worker == nil or look == nil or smock == nil then
		return
	end
	local savedLook, savedSmock = HelperLookRules.toSave(id, look, smock)
	if worker.look == savedLook and worker.smock == savedSmock then
		return
	end
	worker.look, worker.smock = savedLook, savedSmock
	showWorkers(player, save)
	WorkerService.refresh(player)
end

local function onHire(player: Player, rawId: unknown, rawPlace: unknown)
	local id, save = forRequest(player, rawId, not MenuRules.helpers(LiveFlags.isOn))
	if id == nil then
		return
	end
	Telemetry.hook(player, "hire_asked") -- (onboardingV4, issue 4601) a Hire tap, also one with too few coins
	local ok, reason = WorkerRules.canHire(save, id, LiveFlags.isOn)
	if not ok then
		NetService.notice(player, reason or "Can't hire yet", "warning")
		return
	end
	local spent = WorkerRules.hire(save, id, os.time(), LiveFlags.isOn)
	if spent <= 0 then
		return
	end
	WalletService.show(player)
	showWorkers(player, save) -- the stand's prompts and the Helpers button need the new worker at once (issue 696)
	WorkerService.refresh(player)
	PetService.show(player) -- the worker brings a pet slot
	-- (quietNotices) the helper walks in
	NetService.done(player, `{StaffNameService.nameOf(player, id)} works here now`)
	Telemetry.economy(player, "coins", "sink", spent, save.coins, "Shop", `Worker{id}`)
	Telemetry.event(
		player,
		"worker_hired",
		Telemetry.sessionSeconds(player) // 60,
		{ string.lower(id), RecapHireRules.place(rawPlace) }
	)
	LikeAskService.moment(player, "helper")
end

local function onMode(player: Player, rawId: unknown, rawMode: unknown)
	local id, save = forRequest(player, rawId, false)
	local mode = WorkerRules.cleanMode(rawMode)
	local worker: any = if id then save.workers[id] else nil
	if id == nil or mode == nil or worker == nil then
		return
	end
	worker.mode = mode
	player:SetAttribute(`WorkerMode_{id}`, mode)
end

local function onLevel(player: Player, rawId: unknown)
	local id, save = forRequest(player, rawId, false)
	if id == nil or save.workers[id] == nil then
		return
	end
	local spent, reason = WorkerRules.levelUp(save, id)
	if spent <= 0 then
		NetService.notice(player, reason or "Can't level up yet", "warning")
		return
	end
	WalletService.show(player)
	player:SetAttribute(`WorkerLevel_{id}`, save.workers[id].level)
	local level = WorkerRules.levelNow(save.workers[id].level) -- (bigSteps) the level as it is shown
	local name = StaffNameService.nameOf(player, id)
	-- (levelQuiet, issue 3413) no notice on a level up: the Helpers window already shows the new level
	if not LiveFlags.isOn("levelQuiet") then
		-- (helperStats, issue 1248) the notice says what the level gives
		NetService.notice(
			player,
			if LiveFlags.isOn(HelperViewRules.STATS_FLAG)
				then HelperViewRules.levelNotice(name, level)
				else `{name} is level {level}`
		)
	end
	Telemetry.economy(player, "coins", "sink", spent, save.coins, "Shop", `WorkerLevel{id}`)
end

local function finish(player: Player, id: string, job: Job)
	local own = jobs[player]
	if own == nil or own[id] ~= job then
		return
	end
	own[id] = nil
	clearCat(job)
	-- (helperFetch) the helper carries the clean cat out to where they picked it up, and it goes home from there
	local pickAt = job.pickAt
	local fetchOn = pickAt ~= nil and LiveFlags.isOn(HelperFetchRules.FLAG)
	-- (switch helperHandOver, issue 3344) or to the customer waiting for it in the lobby, who takes it there
	local spots = ownerSpots[player]
	local owner = if fetchOn
			and LiveFlags.isOn(HelperReturnRules.FLAG)
			and LiveFlags.isOn(HELPER_WAIT_FLAG)
		then waitingOwner(player, id)
		else nil
	if spots then
		spots[id] = nil
	end
	local back, handAt = 0, 0
	if fetchOn and pickAt then
		local plain
		back, handAt, plain =
			walkHelper(player, id, "return", carriedName(job.kind, true), pickAt, nil, nil, owner)
		if owner and back > plain then
			-- the longer walk comes off this helper's next wash, so their pay per hour stays as it was
			local owed = owedWalk[player] or {}
			owedWalk[player] = owed
			owed[id] = (owed[id] or 0) + back - plain
		end
	end
	if LiveFlags.isOn(HELPER_WAIT_FLAG) and player.Parent == Players then
		-- (switch helperWait, issue 2893) the customer waiting for this cat gets it once the helper has carried it back
		-- (helperHandOver) the moment the helper reaches them with it
		NetService.fire(player, "HelperOwner", "back", id, if owner then handAt else back, job.kind)
	end
	local save = DataService.get(player)
	if save == nil or player.Parent ~= Players then
		return
	end
	-- the worker's pets add to their pay, all together at most +30% (switch pets, tuning worker.petCap)
	local boost = PetService.workerBoost(player, id)
	local coins = math.floor(WorkerRules.pay(job.kind, job.dirt, job.level) * (1 + boost) + 0.5)
	-- (switch coinsAll, issue 1938) 2x and 3x Coins cover the helpers' washes too
	coins += Passes.helperExtra(coins, function(key: string): boolean
		return PassService.owns(player, key)
	end, LiveFlags.isOn(Passes.FLAG) and LiveFlags.isOn(Passes.ALL_FLAG))
	save.coins += coins
	WalletService.show(player)
	IndexService.stamp(player, job.kind, "washed")
	if LiveFlags.isOn(WorkerRules.POPUP_FLAG) then
		-- the owner's client shows the pay over this helper's stand (issue 743): no toast for every cat
		NetService.fire(player, "HelperPaid", id, coins)
	else
		NetService.notice(
			player,
			`+{coins} coins: {StaffNameService.nameOf(player, id)} washed {job.kind}`
		)
	end
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", `Worker{id}`)
	WorkerService.washed:Fire(player)
	restUntil[player] = restUntil[player] or {}
	restUntil[player][id] = os.clock() + back + REST_SECONDS
end

-- menuOnly: the Helpers button opens once the player can pay for a helper (MenuRules.helpersOpen), for the visit.
local function openHelpers(player: Player, save: any)
	if player:GetAttribute(MenuRules.OPEN_ATTRIBUTE) == true then
		return
	end
	local cheapest: number? = nil
	for _, id in WorkerRules.IDS do
		local price = WorkerRules.priceOf(id, LiveFlags.isOn)
		if save.workers[id] == nil and not WorkerRules.WORKERS[id].pass and price then
			cheapest = if cheapest then math.min(cheapest, price) else price
		end
	end
	if MenuRules.helpersOpen(LiveFlags.isOn, save.coins, cheapest) then
		player:SetAttribute(MenuRules.OPEN_ATTRIBUTE, true)
	end
end

-- The level a wash by `worker` (helper `id`) counts at and the seconds it takes for a cat at dirt level `dirt`, and
-- the walk seconds taken off it that this helper was owed (0: none).
local function washTime(
	player: Player,
	id: string,
	worker: any,
	dirt: number
): (number, number, number)
	local level = WorkerRules.cleanLevel(worker.level)
	-- (switch petPerks) the pets beside the player make every helper a little faster
	-- (crateKinds) and a Garden pet beside this helper makes this one faster
	local seconds = PerkRules.helperSeconds(
		WorkerRules.washSeconds(dirt, level),
		PetService.perks(player).helperSpeed + PetService.workerSpeed(player, id)
	)
	-- (helperHandOver) the walk owed for the last hand-over in the lobby comes off this wash
	local owed = owedWalk[player]
	local due: number? = if owed then owed[id] else nil
	local used = 0
	if owed and due then
		local left
		seconds, left = HelperReturnRules.shorten(seconds, due)
		used = due - math.max(left, 0)
		if left > 0 then
			owed[id] = left
		else
			owed[id] = nil
		end
	end
	return level, seconds, used
end

-- (switch helperReach) How many of a spa's helpers are on the way to the counter for a cat they have only claimed.
local function onTheWay(mine: { [string]: Job }): number
	local count = 0
	for _, job in mine do
		if job.claim ~= nil then
			count += 1
		end
	end
	return count
end

-- (switch helperReach, issues 4194 and 4195) Helper `id` sets off for the cat of `kind` at `place` of the line. The
-- cat is only claimed (SpaService.claimForWorker): it sits on the counter with its customer, in plain view, until the
-- helper's pick moment, when the server takes it and its customer walks to the waiting area. A cat that is gone by
-- then (the player took it, its customer left) ends the job: the helper walks back with nothing, the walk time they
-- were owed is theirs again, and they pick another cat once they are back.
local function setOff(
	player: Player,
	id: string,
	worker: any,
	mine: { [string]: Job },
	place: number,
	kind: string,
	now: number
)
	local claim, at, dirt = SpaService.claimForWorker(
		player,
		place,
		kind,
		HelperReachRules.holdSeconds(HelperFetchRules.MAX_WALK, HelperFetchRules.PICK_SECONDS)
	)
	if claim == nil or at == nil or dirt == nil then
		return
	end
	local level, seconds, used = washTime(player, id, worker, dirt)
	local fresh: Job = {
		kind = kind,
		dirt = dirt,
		level = level,
		started = now,
		seconds = seconds,
		cat = nil,
		done = false,
		fetching = true,
		pickAt = at.Position,
		claim = claim,
	}
	mine[id] = fresh
	local travel, pickIn =
		walkHelper(player, id, "fetch", carriedName(kind, false), at.Position, nil, dirt)
	local function reached()
		if jobs[player] ~= mine or mine[id] ~= fresh or fresh.claim == nil then
			return -- the job was dropped: the claim runs out by itself
		end
		fresh.claim = nil
		if SpaService.takeClaimed(player, claim, id) ~= nil then
			return
		end
		mine[id] = nil
		if used > 0 then
			local owed = owedWalk[player] or {}
			owedWalk[player] = owed
			owed[id] = (owed[id] or 0) + used
		end
		-- every device shows nothing in their arms on the walk back (HelperFetchController)
		local folder = folderOf(player, false)
		local station = if folder then folder:FindFirstChild(id) else nil
		local staff = if station then station:FindFirstChild(`CleanACat_NPC_Staff_{id}`) else nil
		if staff then
			staff:SetAttribute(HelperFetchRules.CAT_ATTRIBUTE, HelperReachRules.NO_CAT)
		end
		restUntil[player] = restUntil[player] or {}
		restUntil[player][id] = os.clock() + math.max(travel - pickIn, 0)
	end
	local function seat()
		if jobs[player] == mine and mine[id] == fresh and fresh.fetching then
			fresh.fetching = false
			seatCat(player, id, fresh, false)
		end
	end
	if travel <= 0 then
		reached() -- no staff model to walk: taken at once, as before
		seat()
		return
	end
	fresh.started = now + travel
	task.delay(pickIn, reached)
	task.delay(travel, seat)
end

local function tickPlayer(player: Player)
	local save = DataService.get(player)
	if save == nil or player.Parent ~= Players or SpaLayout.slotOf(player) == nil then
		return
	end
	openHelpers(player, save)
	local own = jobs[player]
	if own == nil then
		own = {}
		jobs[player] = own
	end
	local mine = own :: { [string]: Job }
	local rests = restUntil[player] or {}
	local now = os.clock()
	for _, id in WorkerRules.IDS do
		local worker = save.workers[id]
		if worker == nil then
			continue
		end
		local job = mine[id]
		if job then
			if job.done then
				continue
			end
			local fraction = math.clamp((now - job.started) / job.seconds, 0, 1)
			if fraction >= 1 then
				job.done = true
				seatCat(player, id, job, true)
				task.delay(WorkerRules.SHOW_DONE_SECONDS, finish, player, id, job)
			elseif job.cat then
				job.cat:SetAttribute(WorkerRules.PROGRESS_ATTRIBUTE, math.floor(fraction * 50) / 50)
			end
		elseif now >= (rests[id] or 0) then
			local fetch = LiveFlags.isOn(HelperFetchRules.FLAG)
			-- (switch helperReach, issues 4194 and 4195) the cat is only claimed now and taken when the helper reaches
			-- it; while one helper is on the way to the counter the others wait, so no take moves the line under them
			local reach = fetch and LiveFlags.isOn(HelperReachRules.FLAG)
			if reach and not HelperReachRules.mayClaim(onTheWay(mine)) then
				continue -- the helpers after this one still get their wash's progress this tick
			end
			local line = SpaService.lineForWorkers(player)
			local place = WorkerRules.pick(worker.mode, line)
			local entry = if place then line[place] else nil
			if place and entry and reach then
				setOff(player, id, worker, mine, place, entry.kind, now)
			elseif place and entry then
				local kind, dirt, held, heldAt =
					SpaService.takeForWorker(player, place, entry.kind, fetch, id)
				if kind and dirt then
					local level, seconds = washTime(player, id, worker, dirt)
					local fresh: Job = {
						kind = kind,
						dirt = dirt,
						level = level,
						started = now,
						seconds = seconds,
						cat = nil,
						done = false,
						fetching = false,
						pickAt = nil,
						claim = nil,
					}
					mine[id] = fresh
					-- (helperFetch) the helper walks for the cat first; the wash starts when they are back
					local travel = if fetch and heldAt
						then walkHelper(
							player,
							id,
							"fetch",
							carriedName(kind, false),
							heldAt.Position,
							held,
							dirt
						)
						else 0
					if travel > 0 and heldAt then
						fresh.fetching = true
						fresh.pickAt = heldAt.Position
						fresh.started = now + travel
						task.delay(travel, function()
							if jobs[player] == mine and mine[id] == fresh and fresh.fetching then
								fresh.fetching = false
								seatCat(player, id, fresh, false)
							end
						end)
					else
						if held then
							held:Destroy()
						end
						seatCat(player, id, fresh, false)
					end
				end
			end
			-- one take a tick per spa, so two idle workers never empty the line at once
			if mine[id] then
				break
			end
		end
	end
end

local function dropPlayer(player: Player)
	local running: { [string]: Job } = jobs[player] or {}
	for _, job in running do
		clearCat(job)
	end
	jobs[player] = nil
	restUntil[player] = nil
	ownerSpots[player] = nil
	owedWalk[player] = nil
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		if not isOn() then
			dropPlayer(player)
		end
		WorkerService.refresh(player)
	end
end

local quiet = false -- (quietly) the caller tells the player about the helper itself

-- Lou comes with his pass (issue 518): bought, found on join or the passes switch turned on, he is hired with his
-- station the same moment, once, and then works exactly like Jo and Sam. He stays in the save as any hire.
local function onPass(player: Player, key: string)
	local say = not quiet
	local save = DataService.get(player)
	local info = WorkerRules.WORKERS[key]
	if save == nil or info == nil or not info.pass then
		return
	end
	if not WorkerRules.hirePass(save, key, os.time()) then
		return
	end
	showWorkers(player, save)
	WorkerService.refresh(player)
	PetService.show(player)
	if say and isOn() then
		-- Always sent, also with quietNotices on: the pass can be found on join or when the passes switch goes on,
		-- with nothing on screen to show for it
		NetService.notice(
			player,
			PlainWordsRules.wordsNow(`{info.name} works here now, with his own wash stand`)
		)
	end
	Telemetry.event(
		player,
		"worker_hired",
		Telemetry.sessionSeconds(player) // 60,
		{ string.lower(key) }
	)
end

-- Runs `give`, which grants passes: a helper who comes with one is hired as ever, without a line of his own, because
-- the caller's own line names him (the Starter Pack and the Second Builder's swap, issue 4735). `give` must not yield.
function WorkerService.quietly(give: () -> ())
	quiet = true
	local ok, err = pcall(function(): unknown
		give()
		return nil
	end)
	quiet = false
	if not ok then
		error(err, 0)
	end
end

function WorkerService.Init(_services: { [string]: any })
	AssetStashService.inPlay(function(): unknown
		return jobs
	end)
end

function WorkerService.Start()
	NetService.on("RequestHireWorker", { perSecond = 1, burst = 2 }, onHire)
	NetService.on("RequestWorkerMode", { perSecond = 2, burst = 4 }, onMode)
	-- (issue 4012) the Level up button takes a tap every 0.6 s (BuyGuardRules): at 1 a second a run of level ups lost taps
	NetService.on("RequestWorkerLevel", { perSecond = 2, burst = 3 }, onLevel)
	NetService.on(HelperLookRules.REMOTE, { perSecond = 1, burst = 3 }, onLook)
	NetService.on(HelperReturnRules.REMOTE, { perSecond = 2, burst = 4 }, onOwnerSeat)
	PassService.changed:Connect(onPass)
	DataService.onLoaded:Connect(function(player: Player, save)
		showWorkers(player, save)
		WorkerService.refresh(player)
	end)
	Players.PlayerAdded:Connect(function(player: Player)
		player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(function()
			WorkerService.refresh(player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save then
			showWorkers(player, save)
		end
		player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(function()
			WorkerService.refresh(player)
		end)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local folder = folderOf(player, false)
		if folder then
			folder:Destroy()
		end
		dropPlayer(player)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(refreshAll)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(refreshAll)
	for _, flag in NEEDS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	-- menuOnly takes the hire pads away (and brings them back when it goes off)
	for _, flag in MenuRules.FLAGS do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	-- spaTidy (issue 1756): the stands move along the back wall (SpaLayout.TIDY_SHIFT)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.TIDY_FLAG)
		:Connect(refreshAll)
	-- (issue 2330) with the back wall's one door they stand at SpaLayout.STAND_SPOTS
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.ONE_DOOR_FLAG)
		:Connect(refreshAll)
	-- (helperRow, issue 2839) the stands in the tub row
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.ROW_FLAG)
		:Connect(refreshAll)
	-- (helperLooks) the saved looks show, or every helper goes back to their own
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HelperLookRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save then
					showWorkers(player, save)
				end
			end
			refreshAll()
		end)
	-- Jo's pad label shows his price (switch joPrice, issue 841)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WorkerRules.PRICE_FLAG)
		:Connect(refreshAll)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			if isOn() then
				for _, player in Players:GetPlayers() do
					local ok, err = pcall(function()
						tickPlayer(player)
						return nil :: any
					end)
					if not ok then
						warn("WorkerService:", err)
					end
				end
			end
		end
	end)
	refreshAll()
end

return WorkerService
