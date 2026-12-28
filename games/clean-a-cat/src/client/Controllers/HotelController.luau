--!strict
-- HotelController: the Cat Hotel on the player's own plot (issue 1051, switch catHotel; the server is HotelService,
-- issue 1049). It keeps the server's hotel state (the Hotel event) and shows it:
--   * a prompt on the front desk: "Book a stay" while a guest waits for a free room, "Collect all" while a stay is
--     over, else "Front desk"; a tap opens the hotel's card (UI/HotelWindow), never anything by itself;
--   * a bubble over each bed (UI/HotelBubble): the time left while a guest sleeps, gold with its coins once ready;
--   * a "Check out" prompt on each ready bed, which collects that room.
-- The card's stay buttons ask BookStay(room, length) and its Collect buttons CollectRoom(room?). `length` is hours,
-- or minutes with hotelBig on, exactly as the server reads it. The server checks the room, the length, the guest, the
-- distance and the time, and pays; nothing here decides anything.
--
-- (switch hotelPlay, issue 2545) In the playroom the server moves each guest from play spot to play spot and marks
-- the move on the cat (HotelPlayRules' Play attributes); this walks it there on every client, in any player's hotel,
-- with a little hop that grows for a climb onto a cat tree or a shelf, facing the way it goes and turning to face
-- out at the end. Looks only: where the cat stands is the server's. The bubble and the check-out prompt ride on an
-- Attachment inside the cat, so they follow it, and a finished stay waits on the check-out rug by the desk.
-- (switch hotelStroll, issue 2796) With it on, Effects/HotelStroll takes each walk instead: the cat gets up from its
-- sit, stretches, walks on its legs or hops up, and sits down on the new spot.
-- (switch hotelPath, issue 2990) The server finds a way round the room's pieces and puts its corners on the cat
-- (HotelPathRules.PATH_ATTRIBUTE); both walks follow them, so a guest goes round a cat tree or a bed and into the
-- tunnel by an end. No corners (the switch off, or nothing in the way) is the straight walk as before.
-- (switch hotelLife, issue 3688) Every guest is HotelStroll's standing copy: it walks between spots on its legs and
-- does its spot's activity there (HotelStroll.stay), even with hotelStroll off. A guest drawn again elsewhere (the
-- server redraws the hotel when a pet or a stay changes) walks over from where it was last shown. The plain walk left
-- for Reduced Motion keeps the cat on the floor, with no hop unless it climbs.
-- (switch hotelHops, issue 4731) No walk crosses the room in the air: down off a high spot, along the floor, up onto
-- the next (HotelHopRules). HotelStroll does it for the standing copy; the plain walk near the camera follows the same
-- trip with the sitting cat. Past HotelStroll.FAR nobody can tell, so the plain walk there stays as it was.
--
-- (switch hotelPets, issue 2001) With the switch on the rooms take the player's own spare pets instead of guest
-- cats. The desk then shows one spare pet (the one that pays best first); a tap on its face shows the next. The pet
-- shown is this controller's pick, kept by its id; BookStay sends that id as its third argument and the server
-- reads the pet from the save, so a made up id books nothing. The Pets window learns which pets are asleep here.
-- With no spare pet the server's guest cat waits at the desk as before, and its stay pays as a Common pet's
-- (HotelRules.leanPay), so the desk is never a dead end.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local HotelLifeRules = require(Shared:WaitForChild("HotelLifeRules"))
local HotelPathRules = require(Shared:WaitForChild("HotelPathRules"))
local HotelPlayRules = require(Shared:WaitForChild("HotelPlayRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local HotelViewRules = require(Shared:WaitForChild("HotelViewRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local HotelBubble = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("HotelBubble"))
local HotelStroll =
	require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("HotelStroll"))
local UI = require(script.Parent.Parent:WaitForChild("UI"))

local HotelController = {}

local PROMPT_REACH = 12 -- studs: the desk and the beds sit inside the hotel, well within HotelRules.SERVER_REACH
local TICK_SECONDS = 1 -- the bubbles' times change once a minute at most; read each second while the hotel is open

local player = Players.LocalPlayer
local state: HotelViewRules.State = HotelViewRules.EMPTY
local skew = 0 -- server time minus os.time()
local pets: { CrateRules.Pet } = {} -- (hotelPets) the player's pets, from the Pets event
local pick: number? = nil -- (hotelPets) the id of the pet the desk shows; nil is the best paying spare pet
local shown: HotelViewRules.State = HotelViewRules.EMPTY -- what the window and the desk show: `state`, with the pet

type Bed = { spot: Instance, bubble: HotelBubble.Bubble, prompt: ProximityPrompt }
local desk: ProximityPrompt? = nil
local beds: { [number]: Bed } = {}

local function on(): boolean
	return LiveFlags.isOn(HotelRules.FLAG) and state.open
end

local function now(): number
	return os.time() + skew
end

-- The state the player sees: the server's own, or with hotelPets on the same with the picked spare pet at the desk.
local function show()
	local petsOn = HotelRules.petsHere(LiveFlags.isOn)
	shown = if petsOn then HotelViewRules.withPets(state, pets, pick) else state
	UI.setHotel(shown, skew)
	UI.setPetsAway(if petsOn then HotelRules.away(state.stays) else {})
end

-- The Pets event's list, safe whatever arrives.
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
			and type(entry.star) == "number"
		then
			table.insert(out, {
				id = entry.id,
				kind = entry.kind,
				star = entry.star,
				slot = if type(entry.slot) == "string" then entry.slot else nil,
			})
		end
	end
	return out
end

-- The hotel model in the player's own plot, once the server has placed it.
local function hotelModel(): Instance?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	return if folder then folder:FindFirstChild(HotelRules.AREA_NAME) else nil
end

local function prompt(parent: Instance, action: string): ProximityPrompt
	local made = Instance.new("ProximityPrompt")
	made.Name = "CleanACat_HotelPrompt"
	made.ActionText = action
	made.ObjectText = HotelViewRules.TITLE
	made.HoldDuration = 0
	made.MaxActivationDistance = PROMPT_REACH
	made.RequiresLineOfSight = false
	made.Parent = parent
	return made
end

local function collect(room: number?)
	if not on() then
		return
	end
	Remotes.event(HotelRules.COLLECT_REMOTE):FireServer(room)
end

local function clear()
	if desk then
		desk:Destroy()
		desk = nil
	end
	for room, bed in beds do
		bed.bubble.gui:Destroy()
		bed.prompt:Destroy()
		beds[room] = nil
	end
end

local function refresh()
	if not on() then
		clear()
		return
	end
	local hotel = hotelModel()
	if hotel == nil then
		clear()
		return
	end

	-- the front desk
	local deskSpot = hotel:FindFirstChild(HotelRules.DESK_SPOT, true)
	local current = desk
	if current and (current.Parent == nil or current.Parent ~= deskSpot) then
		current:Destroy()
		desk = nil
	end
	-- (hotelExpeditions) the Expedition Desk's own prompt replaces this front desk (ExpeditionController)
	if desk == nil and deskSpot and not LiveFlags.isOn("hotelExpeditions") then
		local made = prompt(deskSpot, HotelViewRules.PROMPT)
		made.Triggered:Connect(function()
			UI.open(HotelViewRules.WINDOW)
		end)
		desk = made
	end
	local at = now()
	local big = HotelRules.bigHere(LiveFlags.isOn)
	local readyCount = HotelViewRules.ready(state, at, big)
	local made = desk
	if made then
		made.ActionText = if readyCount > 0
			then "Collect all"
			elseif HotelViewRules.bookRoom(shown) then "Book a stay"
			else HotelViewRules.PROMPT
	end

	-- the beds
	for _, row in HotelViewRules.rooms(state, at, big) do
		local spot = hotel:FindFirstChild(HotelRules.ROOM_SPOT_PREFIX .. row.room, true)
		local bed: Bed? = beds[row.room]
		if bed and bed.spot ~= spot then
			bed.bubble.gui:Destroy()
			bed.prompt:Destroy()
			beds[row.room] = nil
			bed = nil
		end
		if bed == nil and spot then
			local room = row.room
			local checkOut = prompt(spot, "Check out")
			checkOut.Enabled = false
			checkOut.Triggered:Connect(function()
				collect(room)
			end)
			local made: Bed = { spot = spot, bubble = HotelBubble.make(spot), prompt = checkOut }
			beds[room] = made
			bed = made
		end
		if bed then
			local ready = row.status == "ready"
			HotelBubble.set(
				bed.bubble,
				if row.status == "asleep" or ready then row.bubble else nil,
				ready
			)
			bed.prompt.Enabled = ready
		end
	end
end

-- (hotelPlay) Playroom walks under way: the cat, where it left, where it goes, when it left and for how long.
-- (hotelPath) `way` is the walk along the floor from `from` to `to` round the pieces, nil for a straight one.
type Walk = {
	from: CFrame,
	to: CFrame,
	start: number,
	time: number,
	way: { HotelPathRules.Point }?,
	path: HotelStroll.Path?,
}
local walks: { [Model]: Walk } = {}
local watched: { [Instance]: RBXScriptConnection } = {}
local spotKinds: { [Instance]: string } = {} -- (hotelStroll) the kind of spot each guest was last on

-- The sitting cat goes from `from` to `to` itself, with no standing copy.
local function plainWalk(
	cat: Model,
	from: CFrame,
	to: CFrame,
	time: number,
	way: { HotelPathRules.Point }?
)
	-- (hotelHops) the same trip as the standing copy's, with nothing to get up from or sit down to
	local path = if HotelStroll.near(to.Position)
		then HotelStroll.tripFor(cat, from, to, false, false, false, time)
		else nil
	walks[cat] = {
		from = from,
		to = to,
		start = os.clock(),
		time = if path then path.trip.total else time,
		way = way,
		path = path,
	}
end

local function startWalk(cat: Model)
	local from = cat:GetAttribute(HotelPlayRules.FROM_ATTRIBUTE)
	local to = cat:GetAttribute(HotelPlayRules.TO_ATTRIBUTE)
	local time = cat:GetAttribute(HotelPlayRules.TIME_ATTRIBUTE)
	if
		typeof(from) ~= "CFrame"
		or typeof(to) ~= "CFrame"
		or type(time) ~= "number"
		or time <= 0
	then
		return
	end
	-- (switch hotelStroll, issue 2796) the cat gets up, stretches, walks or hops and sits down again
	local was = spotKinds[cat]
	local kind = cat:GetAttribute(HotelPlayRules.KIND_ATTRIBUTE)
	if type(kind) == "string" then
		spotKinds[cat] = kind :: string
	else
		spotKinds[cat] = nil
	end
	walks[cat] = nil
	-- (switch hotelPath, issue 2990) the way round the room's pieces, when the server sent one
	local way: { HotelPathRules.Point }? = nil
	local corners = HotelPathRules.decode(cat:GetAttribute(HotelPathRules.PATH_ATTRIBUTE))
	if #corners > 0 then
		local a, b = (from :: CFrame).Position, (to :: CFrame).Position
		table.insert(corners, 1, { x = a.X, z = a.Z })
		table.insert(corners, { x = b.X, z = b.Z })
		way = corners
	end
	if
		HotelStroll.play(
			cat,
			from :: CFrame,
			to :: CFrame,
			math.min(time :: number, 10),
			was,
			way,
			spotKinds[cat]
		)
	then
		return
	end
	plainWalk(cat, from :: CFrame, to :: CFrame, math.min(time :: number, 10), way)
end

local function watch(item: Instance)
	if watched[item] or not item:IsA("Model") then
		return
	end
	local cat = item :: Model
	local kind = cat:GetAttribute(HotelPlayRules.KIND_ATTRIBUTE)
	if type(kind) == "string" then
		spotKinds[item] = kind :: string
	else
		spotKinds[item] = nil
	end
	watched[item] = cat:GetAttributeChangedSignal(HotelPlayRules.MOVE_ATTRIBUTE):Connect(function()
		startWalk(cat)
	end)
	-- (hotelLife) the guest does its spot's thing, or walks over from where its old model was shown last
	task.defer(function()
		if
			not watched[item]
			or not cat:IsDescendantOf(game:GetService("Workspace"))
			or not LiveFlags.isOn(HotelLifeRules.FLAG)
		then
			return
		end
		local room = cat:GetAttribute(HotelRules.ROOM_ATTRIBUTE)
		local seen = if type(room) == "number" then HotelStroll.seen(room) else nil
		local here = cat:GetPivot()
		local gap = if seen then (here.Position - seen.Position).Magnitude else 0
		if seen and gap > 0.5 and gap < HotelLifeRules.REDRAW_FAR then
			if
				HotelStroll.play(
					cat,
					seen,
					here,
					HotelPlayRules.moveTime(gap),
					nil,
					nil,
					spotKinds[cat]
				)
			then
				return
			end
		end
		HotelStroll.stay(cat, spotKinds[cat])
	end)
end

local function unwatch(item: Instance)
	local connection = watched[item]
	if connection then
		connection:Disconnect()
		watched[item] = nil
	end
	spotKinds[item] = nil
	if item:IsA("Model") then
		walks[item :: Model] = nil
	end
end

-- Where a walk puts the cat at `alpha` (0 to 1): along the floor with an eased pace, a hop at the middle, facing the
-- way it goes, then turning to the spot's own facing over the last fifth.
local function walkFrame(walk: Walk, alpha: number): CFrame
	local eased = alpha * alpha * (3 - 2 * alpha)
	local a, b = walk.from.Position, walk.to.Position
	local lift = HotelPlayRules.hop(b.Y - a.Y) * math.sin(math.pi * alpha)
	if LiveFlags.isOn(HotelLifeRules.FLAG) and math.abs(b.Y - a.Y) < 0.6 then
		lift = 0 -- (hotelLife) no hop in place on the floor
	end
	local at = a:Lerp(b, eased) + Vector3.new(0, lift, 0)
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local way = walk.way
	if way then
		-- (hotelPath) along the way round the pieces, facing the way it goes there
		local s = HotelPathRules.length(way) * eased
		local p = HotelPathRules.pointAt(way, s)
		at = Vector3.new(p.x, at.Y, p.z)
		local face = HotelPathRules.facing(way, s)
		flat = if face then Vector3.new(face.x, 0, face.z) else Vector3.zero
	end
	local going = if flat.Magnitude > 0.2
		then CFrame.lookAt(at, at + flat)
		else walk.from.Rotation + at
	if alpha < 0.8 then
		return going
	end
	local turn = (alpha - 0.8) / 0.2
	return going:Lerp(walk.to.Rotation + at, turn)
end

local function stepWalks()
	local clock = os.clock()
	for cat, walk in walks do
		if cat.Parent == nil then
			walks[cat] = nil
			continue
		end
		local alpha = (clock - walk.start) / walk.time
		if alpha >= 1 then
			walks[cat] = nil
			cat:PivotTo(walk.to)
		else
			local path = walk.path
			local at = if path then (HotelStroll.pathAt(path, clock - walk.start)) else nil
			cat:PivotTo(at or walkFrame(walk, alpha))
		end
	end
end

function HotelController.Init(_controllers: { [string]: any }) end

function HotelController.Start()
	Remotes.event(HotelRules.STATE_EVENT).OnClientEvent:Connect(function(raw: unknown)
		state = HotelViewRules.clean(raw)
		if state.now > 0 then
			skew = state.now - os.time()
		end
		show()
		refresh()
	end)
	Remotes.event("Pets").OnClientEvent:Connect(function(raw: unknown)
		pets = cleanPets(raw)
		show()
		refresh()
	end)
	UI.onHotelNextPet(function()
		if not HotelRules.petsHere(LiveFlags.isOn) then
			return
		end
		pick = HotelViewRules.stepPet(state, pets, shown.guest and shown.guest.pet, 1)
		show()
	end)
	UI.onHotelBook(function(room: number, length: number)
		if not on() then
			return
		end
		local guest = shown.guest
		Remotes.event(HotelRules.BOOK_REMOTE)
			:FireServer(room, length, if guest then guest.pet else nil)
	end)
	UI.onHotelCollect(collect)
	-- (hotelPlay) the playroom guests' walks, in every hotel in view
	CollectionService:GetInstanceAddedSignal(HotelPlayRules.TAG):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(HotelPlayRules.TAG):Connect(unwatch)
	for _, item in CollectionService:GetTagged(HotelPlayRules.TAG) do
		watch(item)
	end
	RunService.RenderStepped:Connect(function()
		if next(walks) ~= nil then
			stepWalks()
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HotelRules.FLAG)
		:Connect(refresh)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HotelStroll.FLAG)
		:Connect(function()
			if not LiveFlags.isOn(HotelStroll.FLAG) and not LiveFlags.isOn(HotelLifeRules.FLAG) then
				HotelStroll.stopAll()
			end
		end)
	-- (hotelLife) on: every guest in view starts its activity; off: they sit on their spots as before
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HotelLifeRules.FLAG)
		:Connect(function()
			if LiveFlags.isOn(HotelLifeRules.FLAG) then
				for _, item in CollectionService:GetTagged(HotelPlayRules.TAG) do
					if item:IsA("Model") and item:IsDescendantOf(game:GetService("Workspace")) then
						HotelStroll.stay(item :: Model, spotKinds[item])
					end
				end
			else
				HotelStroll.stopStays()
				if not LiveFlags.isOn(HotelStroll.FLAG) then
					HotelStroll.stopAll()
				end
			end
		end)
	for _, flag in { HotelRules.PETS_FLAG, HotelRules.BIG_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				show()
				refresh()
			end)
	end
	-- the times over the beds, and a hotel model that arrives after the state
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			if on() then
				refresh()
			end
		end
	end)
end

return HotelController
