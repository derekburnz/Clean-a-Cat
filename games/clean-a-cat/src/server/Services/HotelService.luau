--!strict
-- HotelService: the Cat Hotel's guests and stays (HotelRules, issue 1049), behind the switch catHotel with
-- expansionDoor. Opening the hotel and rooms 3 and 4 are BuildService's timed builds; this runs what happens inside.
--
-- While the hotel is open and a room is free, a guest waits at the desk: rolled here (HotelRules.rollGuest at the
-- player's star tier), held for the visit, never saved. The client is told the hotel's state with the event Hotel
-- (HotelRules' view: open, rooms, stays, guest, the server's clock) after every change, and the guests stand in the
-- plot's hotel model: the waiting one at SpotHotelDesk with its suitcase, the sleeping ones on their beds
-- (CleanACat_Cat_<kind>_Loaf_Lite, attributes HotelGuest, HotelRoom and EndsAt), sitting up once their stay is over.
--
--   BookStay(room, hours)  1 a second; switches on, save loaded, hotel open, within HotelRules.SERVER_REACH of the
--                          back door, a guest waiting, `room` a whole number from 1 to the open rooms and free, `hours`
--                          1, 4 or 8. Saves the stay (server time, so it runs while the player is away).
--   CollectRoom(room?)     1 a second; the same checks of place; `room` 1 to 4, or nil for every ready room. Each ended
--                          stay is taken out of the save first, then pays HotelRules.pay plus its gift (bonus coins,
--                          the next bow tier with bowTiers on, or a normal crate with crates on; coins otherwise).
-- (switch crewPlay, issue 3907) the pets of the player's expedition crews are drawn with the guests (CrewPlayRules):
-- they play until their run is done, then leave (crewNoLine) or wait in the lobby. They are never stays: nothing of theirs is saved or paid.
-- No Robux inside the hotel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrewPlayRules = require(Shared:WaitForChild("CrewPlayRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local HotelLifeRules = require(Shared:WaitForChild("HotelLifeRules"))
local HotelPathRules = require(Shared:WaitForChild("HotelPathRules"))
local HotelPlayRules = require(Shared:WaitForChild("HotelPlayRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local IdleRules = require(Shared:WaitForChild("IdleRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SupplyRules = require(Shared:WaitForChild("SupplyRules"))
local VipRules = require(Shared:WaitForChild("VipRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local ExpansionService = require(script.Parent:WaitForChild("ExpansionService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local StationService = require(script.Parent:WaitForChild("StationService"))
local SupplyService = require(script.Parent:WaitForChild("SupplyService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local HotelService = {}

local MAX_PET_ID = 1_000_000_000 -- as PetService: the largest pet id a remote may name

local SLEEP_SUFFIX = "_Loaf_Lite" -- Model-Agent's sleeping twins (PR 1087)
local SUITCASE_OFFSET = CFrame.new(1.6, 0, 0.4) -- beside the waiting guest, from the desk spot
local GUEST_PREFIX = "HotelGuest" -- the guest models' names in the hotel: HotelGuestDesk, HotelGuest1 to 4
local READY_CHECK = 5 -- seconds between looks for stays that just ended, so the guest sits up

local WANDER_TICK = 1 -- seconds between looks for playroom guests ready to move on

local random = Random.new()
local guests: { [Player]: HotelRules.Guest } = {}
-- (hotelPlay, issue 2545) per player: which guest holds which play spot, and when each guest moves on (os.clock())
type Play = { claims: HotelPlayRules.Claims, nextAt: { [string]: number } }
local plays: { [Player]: Play } = {}
-- (hotelPath, issue 2990) each room layout's footprints, ready for walks, by its PlayBlocks and PlayBounds text
local pathRooms: { [string]: HotelPathRules.Room } = {}
local readyShown: { [Player]: { [string]: boolean } } = {}
local crewShown: { [Player]: string } = {} -- (crewPlay) each player's CrewPlayRules.mark when last looked at

local function on(): boolean
	return LiveFlags.isOn(HotelRules.FLAG) and LiveFlags.isOn(ExpansionRules.FLAG)
end

-- The save's stays, read through a check and kept on the save.
local function staysOf(save: any): { [string]: HotelRules.Stay }
	if type(save.hotel) ~= "table" then
		save.hotel = { stays = {} }
	end
	local stays = HotelRules.cleanStays(save.hotel.stays)
	if LiveFlags.isOn(SaveKeep.FLAG) then
		-- A stay this server does not know (a newer server's cat, length or room) is parked in save.hotel.kept,
		-- untouched and unpaid, and its room is free here. A server that knows it puts it back when the room is free.
		local kept = SaveKeep.park(save.hotel.stays, save.hotel.kept, HotelRules.isStranger)
		save.hotel.kept = SaveKeep.restore(kept, stays, HotelRules.checkedStay)
	end
	save.hotel.stays = stays
	return stays
end

-- Everyone to draw in the hotel, by guest key: the room guests and (crewPlay) the pets out on an expedition.
local function guestsOf(save: any): { [string]: HotelRules.Stay }
	local stays = staysOf(save)
	if not CrewPlayRules.on(LiveFlags.isOn) then
		return stays
	end
	local out = table.clone(stays)
	local now = if LiveFlags.isOn(CrewPlayRules.NO_LINE_FLAG) then os.time() else nil
	for key, row in CrewPlayRules.guests(ExpeditionRules.clean(save.expeditions), save.pets, now) do
		out[key] = row
	end
	return out
end

-- (crewPlay) Did a crew leave, come back or get collected since the last look?
local function crewChanged(player: Player, save: any): boolean
	local mark = if CrewPlayRules.on(LiveFlags.isOn)
		then CrewPlayRules.mark(ExpeditionRules.clean(save.expeditions), os.time())
		else ""
	local changed = mark ~= (crewShown[player] or "")
	crewShown[player] = mark
	return changed
end

-- (hotelLife, issue 3688) A guest's next spot: one doing something no other guest does when the switch is on.
local function claimSpot(claims: HotelPlayRules.Claims, kinds: { string }, key: string): number?
	if LiveFlags.isOn(HotelLifeRules.FLAG) then
		return HotelLifeRules.claim(claims, kinds, key, random:NextNumber())
	end
	return HotelPlayRules.claim(claims, #kinds, key, random:NextNumber())
end

-- (hotelLife) How long a guest stays on a spot of `kind`: longer with the switch on, so its activity shows.
local function dwellOn(kind: string?): number
	if LiveFlags.isOn(HotelLifeRules.FLAG) then
		return HotelLifeRules.dwell(kind, random:NextNumber())
	end
	return HotelPlayRules.dwell(kind, random:NextNumber())
end

-- (switch hotelPets, issue 2001) are the rooms for the player's own pets here?
local function petsOn(): boolean
	return HotelRules.petsHere(LiveFlags.isOn)
end

-- (hotelPets) Does `save` send its own pets now: the switch, and a spare pet to send? Without a spare pet a guest
-- cat waits at the desk as before, and its stay pays as a Common pet's (HotelRules.leanPay).
local function petsOnly(save: any): boolean
	return HotelRules.petsOnly(petsOn(), save.pets, staysOf(save))
end

local function isOpen(save: any): boolean
	return HotelRules.open(save.stations, save.expansionUnlocked == true)
end

local function near(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") or SpaLayout.slotOf(player) == nil then
		return false
	end
	local spot = SpaLayout.spot(ExpansionRules.SPOT, player)
	return ((root :: BasePart).Position - spot.Position).Magnitude <= HotelRules.SERVER_REACH
end

-- A cat model for the hotel with no scripts, anchored and out of the way, or nil when none of `names` is there.
local function catModel(names: { string }): Model?
	for _, name in names do
		local base = AssetStashService.find(name)
		if base and base:IsA("Model") then
			local cat = (base :: Model):Clone() :: Model
			for _, piece in cat:GetDescendants() do
				if piece:IsA("Script") or piece:IsA("LocalScript") then
					piece:Destroy()
				elseif piece:IsA("BasePart") then
					local part = piece :: BasePart
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
				end
			end
			return cat
		end
	end
	return nil
end

local function sittingNames(kind: string): { string }
	local names = {}
	for _, suffix in VipRules.RESIDENT_SUFFIXES do
		table.insert(names, `CleanACat_Cat_{kind}{suffix}`)
	end
	return names
end

-- Puts the guests into `hotel` (the plot's hotel model), replacing any already there.
local function drawGuests(player: Player, hotel: Model)
	for _, child in hotel:GetChildren() do
		if
			string.sub(child.Name, 1, #GUEST_PREFIX) == GUEST_PREFIX
			or child.Name == "HotelSuitcase"
		then
			child:Destroy()
		end
	end
	local save = DataService.get(player)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if save == nil or assets == nil or not on() then
		return
	end
	local raw = hotel:GetAttribute(HotelRules.GUEST_SCALE_ATTRIBUTE)
	local scale = if type(raw) == "number" and raw > 0.2 and raw < 3 then raw else 1
	local now = os.time()
	local stays = staysOf(save)
	local drawn = guestsOf(save)
	-- (hotelPlay, issues 2545 and 2546) in the playroom a guest stands on the play spot it holds, and once its stay
	-- is over it waits on the check-out rug by the desk; nobody shares a play spot
	local isPlay = hotel:GetAttribute(HotelPlayRules.PLAY_ATTRIBUTE) == true
	local kinds = HotelPlayRules.kinds(hotel:GetAttribute(HotelPlayRules.KINDS_ATTRIBUTE))
	local play: Play? = nil
	local outAt: { [number]: number } = {}
	if isPlay then
		local made: Play = plays[player] or { claims = {}, nextAt = {} }
		plays[player] = made
		play = made
		local playing: { [string]: boolean } = {}
		local ready: { number } = {}
		for key, stay in drawn do
			if now >= stay.endsAt then
				table.insert(ready, tonumber(key) or 0)
			else
				playing[key] = true
			end
		end
		HotelPlayRules.prune(made.claims, #kinds, playing)
		for key in made.nextAt do
			if not playing[key] then
				made.nextAt[key] = nil -- the same pet or room plays a full turn on its first spot next time
			end
		end
		outAt = HotelPlayRules.outPlaces(ready, HotelPlayRules.OUT_SPOTS)
	end
	for key, stay in drawn do
		local isCrew = stays[key] == nil
		local spot = hotel:FindFirstChild(HotelRules.ROOM_SPOT_PREFIX .. key, true)
		local ready = now >= stay.endsAt
		local kind: string? = nil
		if play then
			local at: number? = nil
			if ready then
				spot = hotel:FindFirstChild(
					HotelPlayRules.OUT_PREFIX .. (outAt[tonumber(key) or 0] or 1),
					true
				)
			else
				at = HotelPlayRules.spotOf(play.claims, key)
				if at == nil then
					at = claimSpot(play.claims, kinds, key)
				end
				if at then
					spot = hotel:FindFirstChild(HotelPlayRules.PLAY_PREFIX .. at, true)
					kind = kinds[at]
					if play.nextAt[key] == nil then
						play.nextAt[key] = os.clock() + dwellOn(kind)
					end
				else
					spot = nil
				end
			end
		end
		if spot == nil or not spot:IsA("Attachment") then
			continue
		end
		local names = sittingNames(stay.kind)
		if not ready and not isPlay then -- a playing cat sits up: it walks from spot to spot
			table.insert(names, 1, `CleanACat_Cat_{stay.kind}{SLEEP_SUFFIX}`)
		end
		local isPet = stay.pet ~= nil
		if isPet then
			-- (hotelPets) the player's own pet: its pet model, which has one pose
			names = { `CleanACat_Pet_{stay.kind}` }
		end
		local cat = catModel(names)
		if cat and isPet then
			-- the pet at its stars, as the garden draws it
			for _, piece in cat:GetDescendants() do
				local level = piece:GetAttribute("StarLevel")
				if piece:IsA("Model") and type(level) == "number" and level > (stay.star or 1) then
					piece:Destroy()
				end
			end
			cat:SetAttribute(HotelRules.PET_GUEST_ATTRIBUTE, stay.pet)
		end
		if cat then
			cat.Name = GUEST_PREFIX .. key
			cat:SetAttribute(HotelRules.GUEST_ATTRIBUTE, stay.kind)
			cat:SetAttribute(HotelRules.ROOM_ATTRIBUTE, tonumber(key))
			cat:SetAttribute(HotelRules.ENDS_ATTRIBUTE, stay.endsAt)
			cat:SetAttribute("Ready", ready)
			if isCrew then
				cat:SetAttribute(CrewPlayRules.CREW_ATTRIBUTE, true)
			end
			IdleRules.mark(cat, "room", LiveFlags.isOn(IdleRules.FLAG)) -- (switch catIdles, issue 1139)
			cat:ScaleTo(scale)
			local at = (spot :: Attachment).WorldCFrame
			if isCrew and ready then
				at -= Vector3.new(0, CrewPlayRules.WAIT_DROP, 0)
			end
			cat:PivotTo(at)
			if isPlay then
				-- the stay's bubble and its check-out prompt ride on the cat (HotelController finds this by name)
				local body = cat:FindFirstChildWhichIsA("BasePart", true)
				if body then
					local mark = Instance.new("Attachment")
					mark.Name = HotelRules.ROOM_SPOT_PREFIX .. key
					mark.Parent = body
					mark.WorldCFrame = cat:GetPivot()
				end
				if kind then
					cat:SetAttribute(HotelPlayRules.KIND_ATTRIBUTE, kind)
				end
				cat:AddTag(HotelPlayRules.TAG)
			end
			cat.Parent = hotel
		end
	end
	-- (hotelPets) nobody waits at the desk while the player has a spare pet to send
	local guest = if petsOnly(save) then nil else guests[player]
	local desk = hotel:FindFirstChild(HotelRules.DESK_SPOT, true)
	if guest and desk and desk:IsA("Attachment") then
		local at = (desk :: Attachment).WorldCFrame
		local cat = catModel(sittingNames(guest.kind))
		if cat then
			cat.Name = GUEST_PREFIX .. "Desk"
			cat:SetAttribute(HotelRules.GUEST_ATTRIBUTE, guest.kind)
			IdleRules.mark(cat, "room", LiveFlags.isOn(IdleRules.FLAG)) -- (switch catIdles, issue 1139)
			cat:ScaleTo(scale)
			cat:PivotTo(at)
			cat.Parent = hotel
		end
		local suitcase = assets:FindFirstChild(HotelRules.SUITCASE_ASSET)
		if suitcase and suitcase:IsA("Model") then
			local bag = (suitcase :: Model):Clone() :: Model
			bag.Name = "HotelSuitcase"
			for _, piece in bag:GetDescendants() do
				if piece:IsA("BasePart") then
					(piece :: BasePart).Anchored = true
					(piece :: BasePart).CanCollide = false
				end
			end
			bag:PivotTo(at * SUITCASE_OFFSET)
			bag.Parent = hotel
		end
	end
end

local function hotelModel(player: Player): Model?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	local hotel = if folder then folder:FindFirstChild(HotelRules.AREA_NAME) else nil
	return if hotel and hotel:IsA("Model") then hotel :: Model else nil
end

-- (hotelPath, issue 2990) The way from `from` to `to` round the playroom's pieces: its points in the room's frame
-- (for its length) and its corners in world X and Z (for the cat's attribute), or nil for a straight walk (a room
-- with no footprints, or nothing in the way).
local function pathWay(
	hotel: Model,
	from: Vector3,
	to: Vector3
): { points: { HotelPathRules.Point }, corners: string }?
	local blocks = hotel:GetAttribute(HotelPathRules.BLOCKS_ATTRIBUTE)
	local bounds = hotel:GetAttribute(HotelPathRules.BOUNDS_ATTRIBUTE)
	if type(blocks) ~= "string" or blocks == "" then
		return nil
	end
	local key = blocks .. "|" .. tostring(bounds)
	local room = pathRooms[key]
	if room == nil then
		room = HotelPathRules.room(HotelPathRules.parse(blocks), HotelPathRules.parseBounds(bounds))
		pathRooms[key] = room
	end
	local pivot = hotel:GetPivot()
	local a, b = pivot:PointToObjectSpace(from), pivot:PointToObjectSpace(to)
	local points = HotelPathRules.route(room :: HotelPathRules.Room, a.X, a.Z, b.X, b.Z)
	if #points <= 2 then
		return nil
	end
	local world: { HotelPathRules.Point } = {}
	for _, p in points do
		local at = pivot:PointToWorldSpace(Vector3.new(p.x, a.Y, p.z))
		table.insert(world, { x = at.X, z = at.Z })
	end
	return { points = points, corners = HotelPathRules.encode(world) }
end

-- (hotelPlay, issue 2545) Moves the playroom guests whose time on their spot is up to a free spot of their own. The
-- server holds the spots and puts each cat on its new one at once; the cat carries where it came from, so every
-- client walks it there (HotelController). A cat with no free spot to go to stays where it is a while longer.
local function wander(player: Player)
	local play = plays[player]
	local hotel = hotelModel(player)
	if play == nil or hotel == nil or hotel:GetAttribute(HotelPlayRules.PLAY_ATTRIBUTE) ~= true then
		return
	end
	local kinds = HotelPlayRules.kinds(hotel:GetAttribute(HotelPlayRules.KINDS_ATTRIBUTE))
	local clock = os.clock()
	for _, child in hotel:GetChildren() do
		local room = child:GetAttribute(HotelRules.ROOM_ATTRIBUTE)
		if
			not child:IsA("Model")
			or type(room) ~= "number"
			or child:GetAttribute("Ready") == true
		then
			continue
		end
		local cat = child :: Model
		local key = tostring(room)
		local due = play.nextAt[key]
		if due ~= nil and clock < due then
			continue
		end
		local at = claimSpot(play.claims, kinds, key)
		local spot = if at
			then hotel:FindFirstChild(HotelPlayRules.PLAY_PREFIX .. at, true)
			else nil
		local kind = if at then kinds[at] else nil
		if spot == nil or not spot:IsA("Attachment") then
			play.nextAt[key] = clock + dwellOn(nil)
			continue
		end
		local from = cat:GetPivot()
		local to = (spot :: Attachment).WorldCFrame
		local walk = HotelPlayRules.moveTime((to.Position - from.Position).Magnitude)
		-- (switch hotelPath, issue 2990) round the room's pieces, timed by the way's length
		local corners: string? = nil
		if LiveFlags.isOn(HotelPathRules.FLAG) then
			local way = pathWay(hotel, from.Position, to.Position)
			if way then
				walk = HotelPathRules.moveTime(HotelPathRules.length(way.points))
				corners = way.corners
			end
		end
		cat:PivotTo(to)
		cat:SetAttribute(HotelPathRules.PATH_ATTRIBUTE, corners)
		cat:SetAttribute(HotelPlayRules.FROM_ATTRIBUTE, from)
		cat:SetAttribute(HotelPlayRules.TO_ATTRIBUTE, to)
		cat:SetAttribute(HotelPlayRules.TIME_ATTRIBUTE, walk)
		cat:SetAttribute(HotelPlayRules.KIND_ATTRIBUTE, kind)
		local count = cat:GetAttribute(HotelPlayRules.MOVE_ATTRIBUTE)
		cat:SetAttribute(
			HotelPlayRules.MOVE_ATTRIBUTE,
			(if type(count) == "number" then count else 0) + 1
		)
		play.nextAt[key] = clock + walk + dwellOn(kind)
	end
end

-- Tells the client the hotel as it is now.
local function send(player: Player)
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local open = on() and isOpen(save)
	NetService.fire(player, HotelRules.STATE_EVENT, {
		open = open,
		rooms = if open then HotelRules.rooms(save.stations) else 0,
		stays = if open then staysOf(save) else {},
		guest = if open and not petsOnly(save) then guests[player] else nil,
		lean = petsOn(), -- (hotelPets) a guest cat's stay pays as a Common pet's: the stay buttons show that pay
		now = os.time(),
	})
end

-- Brings the save and the desk up to date: a save whose door was unlocked before catHotel has the hotel built, a built
-- hotel keeps the door open when the switch goes off, and a free room gets a guest. True when anything changed.
local function settle(player: Player): boolean
	local save = DataService.get(player)
	if save == nil or not on() then
		return false
	end
	local changed = false
	if save.expansionUnlocked == true and save.stations[HotelRules.ID] ~= true then
		save.stations[HotelRules.ID] = true
		changed = true
	elseif save.stations[HotelRules.ID] == true and save.expansionUnlocked ~= true then
		save.expansionUnlocked = true
		changed = true
	end
	if changed then
		ExpansionService.show(player)
	end
	if not isOpen(save) then
		return changed
	end
	local stays = staysOf(save)
	-- (hotelPets) a guest is kept ready even while the player sends pets: it shows and can be booked only while
	-- they have no spare pet (petsOnly), and is there the moment the last spare pet goes to bed
	if
		guests[player] == nil
		and not ExpeditionRules.on(LiveFlags.isOn)
		and HotelRules.freeRoom(stays, HotelRules.rooms(save.stations))
	then
		guests[player] = HotelRules.rollGuest(function()
			return random:NextNumber()
		end, player:GetAttribute(CatRules.TIER_ATTRIBUTE) :: number?)
		changed = true
	end
	return changed
end

local function redraw(player: Player)
	local hotel = hotelModel(player)
	if hotel then
		drawGuests(player, hotel)
	end
	send(player)
end

-- (switch hotelBig, issue 1860) are the new stays and the checkout roll on?
local function bigOn(): boolean
	return HotelRules.bigHere(LiveFlags.isOn)
end

-- (hotelPets) Puts the player's own pet `rawPet` to bed in `room` for `minutes`. The pet stays in the save's pets: the
-- stay names its id, and while it does the pet takes no slot and is not fused (HotelRules.away).
local function bookPet(player: Player, save: any, room: number, minutes: number, rawPet: unknown)
	local id = Guard.int(rawPet, 1, MAX_PET_ID)
	if id == nil then
		return
	end
	local stays = staysOf(save)
	local ok, reason =
		HotelRules.canBookPet(stays, HotelRules.rooms(save.stations), room, minutes, save.pets, id)
	if not ok then
		NetService.notice(player, reason or "Can't book that room", "warning")
		return
	end
	local pet: CrateRules.Pet? = nil
	for _, own in save.pets do
		if own.id == id then
			pet = own
			break
		end
	end
	if pet == nil then
		return
	end
	local stay = HotelRules.bookPet(stays, room, minutes, pet, os.time())
	PetService.show(player) -- the pen and the garden: the pet is in its room now
	settle(player) -- with the last spare pet in bed a guest cat waits at the desk
	redraw(player)
	if not LiveFlags.isOn("fewToasts") then
		NetService.notice(player, `{pet.kind} is asleep in room {room}`)
	end
	Telemetry.event(player, "hotel_booked", minutes, { stay.rarity, "pet" })
end

local function onBook(player: Player, rawRoom: unknown, rawLength: unknown, rawPet: unknown)
	-- (hotelExpeditions) new bookings are the Expedition Desk's now; a stay already running is still collected
	if not on() or ExpeditionRules.on(LiveFlags.isOn) then
		return
	end
	local big = bigOn()
	local room = Guard.int(rawRoom, 1, HotelRules.MAX_ROOMS)
	-- (hotelBig) the client asks in minutes with the switch on and in hours without it, as it always did; both read
	-- the same switch, and canBook turns away any length that is not on offer
	local asked = Guard.int(rawLength, 1, 8 * 60)
	local minutes = if asked == nil then nil elseif big then asked else asked * 60
	local save = DataService.get(player)
	if room == nil or minutes == nil or save == nil or not isOpen(save) or not near(player) then
		return
	end
	-- (hotelPets) with a spare pet the rooms take pets only; with none the guest cat is booked as before, lean
	local lean = petsOn()
	if lean and (rawPet ~= nil or petsOnly(save)) then
		bookPet(player, save, room, minutes, rawPet)
		return
	end
	local stays = staysOf(save)
	local guest = guests[player]
	local ok, reason =
		HotelRules.canBook(stays, HotelRules.rooms(save.stations), room, minutes, guest, big)
	if not ok or guest == nil then
		NetService.notice(player, reason or "Can't book that room", "warning")
		return
	end
	HotelRules.book(stays, room, minutes, guest, os.time(), big, lean)
	guests[player] = nil
	settle(player)
	redraw(player)
	-- (fewToasts, issue 1882) the cat is in its bed in front of the player and on the room's card: no toast as well
	if not LiveFlags.isOn("fewToasts") then
		NetService.notice(player, `{CatRules.displayName(guest.kind)} is asleep in room {room}`)
	end
	Telemetry.event(
		player,
		"hotel_booked",
		minutes,
		{ guest.rarity, if lean then "lean" else "cat" }
	)
end

-- The gift for a stay that paid `coins`: what it is, the words for the popup, and the extra coins (bonus or fallback).
local function giveGift(
	player: Player,
	save: any,
	stay: HotelRules.Stay,
	coins: number
): (string, string, number)
	local gift = HotelRules.gift(stay.hours, random:NextNumber())
	if gift == "bow" and LiveFlags.isOn(BowRules.FLAG) then
		local tier = HotelRules.nextBow(BowRules.TIERS, save.bows)
		if tier then
			save.bows[tier] = true
			save.bow = BowRules.best(save.bows) -- the tier in use is always the best one owned
			player:SetAttribute(BowRules.ATTRIBUTE, save.bow)
			return "bow", `a {BowRules.TIER[tier].name} bow`, 0
		end
	elseif gift == "crate" and LiveFlags.isOn(CrateRules.FLAG) then
		if PetService.give(player, HotelRules.GIFT_CRATE, 1) then
			return "crate", "a crate", 0
		end
	end
	local bonus = HotelRules.bonus(coins)
	return "coins", `{bonus} bonus coins`, bonus
end

-- (switch hotelBig, issue 1860) The reward a checkout rolls, on top of the stay's coins: what it is, the words for
-- the scene and the popup, and the extra coins it pays. The roll walks the very list the stay's button showed
-- (HotelRules.rollList), and the crate kinds that need crateTypes fold into the Bubble Crate while it is off, so
-- nothing can be rolled that was not shown.
local function giveReward(
	player: Player,
	stay: HotelRules.Stay,
	coins: number
): (string, string, number)
	local types = HotelRules.typesHere(LiveFlags.isOn)
	local reward = HotelRules.rollReward(HotelRules.minutesOf(stay), random:NextNumber(), types)
	local extra = HotelRules.rewardCoins(reward, coins)
	if extra > 0 then
		return reward, `{extra} more coins`, extra
	end
	if reward == "supply3" then
		local item = SupplyRules.ITEMS[random:NextInteger(1, #SupplyRules.ITEMS)]
		local added, paid = SupplyService.give(player, item, HotelRules.SUPPLY_USES)
		local text = SupplyRules.rewardText(item, added, paid)
		if text then
			Telemetry.event(player, "supply_earned", added, { item, "hotel_stay" })
			return reward, text, 0
		end
	end
	local crate = HotelRules.REWARD_CRATES[reward]
	if crate and LiveFlags.isOn(CrateRules.FLAG) then
		if PetService.give(player, crate, 1) then
			Telemetry.event(player, "crate_earned", 1, { "hotel_stay" })
			return reward, "a crate", 0
		end
	end
	return "none", "nothing extra", 0
end

local function onCollect(player: Player, rawRoom: unknown)
	if not on() then
		return
	end
	local room = if rawRoom == nil then nil else Guard.int(rawRoom, 1, HotelRules.MAX_ROOMS)
	local save = DataService.get(player)
	if (rawRoom ~= nil and room == nil) or save == nil or not isOpen(save) or not near(player) then
		return
	end
	-- every ended stay leaves the save before anything is paid, so a stay pays once
	local out = HotelRules.checkOut(staysOf(save), room, os.time())
	if #out == 0 then
		return
	end
	for _, entry in out do
		local stay = entry.stay
		local big = bigOn()
		local coins = HotelRules.payStay(stay, big)
		-- an if-statement, not an if-expression: an expression would keep only the first of the three
		local gift, giftText, extra
		if big then
			gift, giftText, extra = giveReward(player, stay, coins)
		else
			gift, giftText, extra = giveGift(player, save, stay, coins)
		end
		save.coins += coins + extra
		NetService.fire(player, "HotelPaid", entry.room, coins + extra, gift, giftText, stay.kind)
		NetService.notice(
			player,
			`{if stay.pet then stay.kind else CatRules.displayName(stay.kind)} checked out: {coins} coins and {giftText}`,
			"info",
			stay.kind
		)
		Telemetry.economy(
			player,
			"coins",
			"source",
			coins + extra,
			save.coins,
			"Gameplay",
			"hotel_stay"
		)
		Telemetry.event(
			player,
			"hotel_collected",
			HotelRules.minutesOf(stay),
			{ stay.rarity, gift }
		)
	end
	WalletService.show(player)
	-- (christmasEvent, issue 2051) bells for each stay collected
	local BellService = require(script.Parent:WaitForChild("BellService")) :: any
	BellService.earn(player, "hotel", #out)
	-- (hotelPets) a pet that checked out is back in the pen and the garden
	for _, entry in out do
		if entry.stay.pet ~= nil then
			PetService.show(player)
			break
		end
	end
	settle(player)
	redraw(player)
end

function HotelService.Init(_services: { [string]: any })
	AssetStashService.inPlay(function(): unknown
		return guests
	end)
end

function HotelService.Start()
	NetService.on(HotelRules.BOOK_REMOTE, { perSecond = 1, burst = 2 }, onBook)
	NetService.on(HotelRules.COLLECT_REMOTE, { perSecond = 1, burst = 2 }, onCollect)
	-- the plot drawn again (a build started or ended, the switches, the street): its hotel gets its guests back
	StationService.onDrawn(function(player: Player, folder: Folder)
		settle(player)
		local save = DataService.get(player)
		if save then
			crewChanged(player, save) -- drawn as they are now, just below
		end
		local hotel = folder:FindFirstChild(HotelRules.AREA_NAME)
		if hotel and hotel:IsA("Model") then
			drawGuests(player, hotel :: Model)
		end
		send(player)
	end)
	DataService.onLoaded:Connect(function(player: Player)
		if settle(player) then
			StationService.refresh(player)
		else
			send(player)
		end
	end)
	for _, flag in { HotelRules.FLAG, ExpansionRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					settle(player)
					send(player)
				end
			end)
	end
	-- (hotelPets) the desk's guest comes or goes with the switch, so the desk is drawn again; (crewPlay) so do crews
	for _, flag in
		{
			HotelRules.PETS_FLAG,
			HotelRules.BIG_FLAG,
			CrewPlayRules.FLAG,
			CrewPlayRules.NO_LINE_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for _, player in Players:GetPlayers() do
					settle(player)
					redraw(player)
				end
			end)
	end
	-- (hotelPets) a pet got, fused or put in a slot: the desk's guest comes or goes with the last spare pet
	PetService.onShow(function(player: Player)
		if not on() then
			return
		end
		-- (crewPlay) ExpeditionService shows the pets again when a crew leaves and when it is collected
		local save = DataService.get(player)
		local crewMoved = save ~= nil and crewChanged(player, save)
		if petsOn() then
			settle(player)
			redraw(player)
		elseif crewMoved then
			redraw(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		guests[player] = nil
		readyShown[player] = nil
		plays[player] = nil
		crewShown[player] = nil
	end)
	-- (hotelPlay) the playroom guests move from spot to spot
	task.spawn(function()
		while true do
			task.wait(WANDER_TICK)
			if not on() then
				continue
			end
			for player in plays do
				if player.Parent == Players then
					wander(player)
				end
			end
		end
	end)
	-- a stay that ended while the player is here: the guest sits up with its coin bubble
	task.spawn(function()
		while true do
			task.wait(READY_CHECK)
			if not on() then
				continue
			end
			local now = os.time()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save == nil or not isOpen(save) then
					continue
				end
				local shown = readyShown[player] or {}
				readyShown[player] = shown
				local fresh = crewChanged(player, save) -- (crewPlay) a crew's time is up: it leaves its spot
				for key, stay in staysOf(save) do
					local mark = `{key}:{stay.endsAt}`
					if now >= stay.endsAt and not shown[mark] then
						shown[mark] = true
						fresh = true
					end
				end
				if fresh then
					redraw(player)
				end
			end
		end
	end)
end

return HotelService
