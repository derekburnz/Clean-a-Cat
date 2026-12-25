--!strict
-- OwnerPickup: the clean cat walks back to its owner (issue 1247 part 3, switch ownerPickup; Derek 2026-11-30: "make it
-- walk back to the customer that goes to door to meet cat and pick it up in crate or arms and a heart pops up customer
-- smiles and walks away dissapearing so thats the loop").
--
--   wait    the player asks for a cat (CarryController): the customer at that place is copied on this device. When
--           the server takes their figure away (the line moves up), the copy steps STEP_ASIDE studs off the line by
--           the door, turns back to face the spa and waits there, smiling, with no heart bar
--   meet    the cat's wash is done (Moments.CatReturned, EffectsController): CatWalkOut walks the clean cat to the
--           waiting owner of that cat instead of to the line's front
--   home    on arrival a heart pops over the owner, the clean cat sits in their carrier, and they walk off happy and
--           fade (CustomerLeave, happy)
--
-- Client only and cosmetic: the server never knows of the copy. It has no tags, prompts or collisions. An owner who
-- waits WAIT_SECONDS (a wash given up) walks off happy anyway, and at most MAX_WAITING wait at once; the oldest goes
-- first. With the switch off nothing is copied and CatWalkOut walks the cat to the line's front as before.
--
-- (switch waitLeft, issue 1867) On the big spa's plot the owner does not step aside into the line: they walk to a
-- waiting spot left of the entrance (shared/WaitAreaRules: back from the counter, along the front, in), up to
-- WaitAreaRules.SPOTS of them, and when their cat is done they walk to the entrance and meet it there.
--
-- (switch flatCustomers, issue 1579 step two) A flat customer is not cloned as it stands, mid pose: the owner is a
-- second, fresh build of the same customer (CustomerLineController.twinOf), drawn by Spa/FlatFigures like the ones in
-- the line. So it is told where its ground is and never moved, it walks on its own legs, and it leaves through
-- CustomerLeave.walkOff with no further copy.
--
-- (switch waitCarrier, issue 2536; shared/WaitCarrierRules) An owner who reaches a seat sets their carrier on the
-- floor in front of them. Their clean cat walks straight to it (they stay seated), curls up in it, and they pick it
-- up and walk out; a walk that has not arrived after WaitCarrierRules.STUCK_SECONDS puts the cat in it anyway.
--
-- (switch helperWait, issue 2893; Derek 2026-12-11: "make sure helpers go to waiting area and sit properly after
-- their cats are taken by helpers and not just players") A customer whose cat one of the player's helpers takes is
-- copied and waits the same way (the server says so first, HelperOwner "take"), only where the waiting area is. Such an
-- owner is kept for that helper: the player's own wash never meets them. When the helper's wash is done and the cat is
-- carried back (HelperOwner "back"), it curls up in their floor carrier or goes in the one on their arm, and they
-- walk out happy.
--
-- (switch seatApart, issue 4636; WaitAreaRules) No two owners on one place: a place is free by where the others are,
-- an owner whose cat is on its way back keeps theirs until they have set off, the owners move over when the seats
-- change, and one who found every place held stands in a second row until a seat is free.
--
-- API
--   OwnerPickup.FLAG
--   OwnerPickup.expect(place)            the customer at line place `place` is about to hand over their cat
--   OwnerPickup.meet(cat, kind?) -> bool walks `cat` (the tub cat) to its waiting owner; false when none waits
--   OwnerPickup.back()                   (switch catBack) the cat taken last was put back: its owner is in the line again
--   OwnerPickup.gaveUp(kind?, home)      (switch giveUpClear) that cat's wash was given up: its owner stops waiting
--   OwnerPickup.helperTake(id, place)    (helperWait) helper `id` takes the customer at line place `place`
--   OwnerPickup.helperBack(id, seconds, kind?)  (helperWait) helper `id` brings the clean cat back in `seconds`
--   OwnerPickup.waitingCount() -> number
--   OwnerPickup.asideAt(start, index) -> CFrame   pure: where the `index`th waiting owner stands, from their spot
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DoorLeaveRules = require(Shared:WaitForChild("DoorLeaveRules"))
local HelperReturnRules = require(Shared:WaitForChild("HelperReturnRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WaitAreaRules = require(Shared:WaitForChild("WaitAreaRules"))
local WaitCarrierRules = require(Shared:WaitForChild("WaitCarrierRules"))

local Client = script.Parent.Parent :: Instance
local EffectsFolder = Client:WaitForChild("Effects")
local CatWalkOut = require(EffectsFolder:WaitForChild("CatWalkOut")) :: any
local CustomerLeave = require(EffectsFolder:WaitForChild("CustomerLeave")) :: any
local CustomerMotion = require(EffectsFolder:WaitForChild("CustomerMotion")) :: any
local Effects = require(EffectsFolder) :: any
local FlatFigures = require(script.Parent:WaitForChild("FlatFigures"))

local OwnerPickup = {}

OwnerPickup.FLAG = "ownerPickup"
OwnerPickup.HELPER_FLAG = "helperWait"
OwnerPickup.FOLDER_NAME = "CleanACat_OwnerWaits"
OwnerPickup.STEP_ASIDE = 4 -- studs off the line, the way CustomerLeave walks out (its SIDE)
OwnerPickup.SPACING = 2.5 -- studs between two waiting owners
OwnerPickup.STEP_SECONDS = 1.2
OwnerPickup.MEET_GAP = 2.5 -- studs in front of the owner where the cat stops
OwnerPickup.HAND_PAUSE = 0.6 -- seconds with the cat in the carrier before they set off
OwnerPickup.WAIT_SECONDS = 300
OwnerPickup.MAX_WAITING = 2
local TAKE_SECONDS = 6 -- the figure must leave this long after the ask, or the take was refused and the copy goes
local CUSTOMERS_FOLDER = "Customers"
local PLACE_ATTRIBUTE = "LinePlace"
local FILL_ATTRIBUTE = "HeartFill"
local LEAVING_ATTRIBUTE = "LineLeaving" -- FigureService: the customer is leaving the line (helperWait)
local EMPTY_HAND_ATTRIBUTE = "CarrierHidden" -- CounterCrate.EMPTY_HAND_ATTRIBUTE: no carrier on the arm

type Owner = {
	copy: Model,
	kind: string?,
	since: number,
	index: number,
	spot: number?, -- (waitLeft) the waiting spot they hold
	at: Vector3?, -- (seatApart) where that place is, on the floor
	stop: (() -> ())?, -- (waitLeft) ends the walk they are on
	arriveAt: number?, -- (waitLeft) os.clock() their walk to the pickup end reaches it
	carrier: Model?, -- (waitCarrier) their carrier on the floor in front of their seat
	handWas: unknown, -- (waitCarrier) their EMPTY_HAND_ATTRIBUTE before the carrier was set down
	handSeen: { [any]: number }?, -- (oneCrate) the arm carrier's own Transparency, by part, while it is hidden
	helper: string?, -- (helperWait) the helper who took their cat: only that helper's wash meets them
}

local waiting: { Owner } = {}
-- (helperWait, issue 2900) helpers' customers whose cat is on its way back: off `waiting`, but their seat stays theirs
-- until they walk off, so no new waiter is put on it meanwhile
-- (seatApart) every owner who is leaving is here until they are clear of their place, the player's own too
local handing: { Owner } = {}
local settling = false -- (seatApart) the loop that keeps the owners on the seats runs
local SETTLE_SECONDS = 0.5
local player = Players.LocalPlayer

local function isOn(): boolean
	return LiveFlags.isOn(OwnerPickup.FLAG)
end

-- (waitLeft) Is the waiting area there: the switch on and the player on the big spa's plot, which has its spots?
local function waitArea(): boolean
	return LiveFlags.isOn(WaitAreaRules.FLAG)
		and SpaLayout.onPlot(player)
		and SpaLayout.plotSpot(WaitAreaRules.spotName(1, SpaLayout.inside())) ~= nil
end

local function apart(): boolean
	return LiveFlags.isOn(WaitAreaRules.APART_FLAG)
end

-- (seatApart) `owner` is off `waiting` but still on their place: it stays theirs until letGo.
local function hold(owner: Owner)
	if table.find(handing, owner) == nil then
		table.insert(handing, owner)
	end
end

-- `owner` sets off from their place: it is free now, or (seatApart) once they are clear of it.
local function letGo(owner: Owner)
	local function free()
		local held = table.find(handing, owner)
		if held then
			table.remove(handing, held)
		end
	end
	if apart() then
		task.delay(WaitAreaRules.GET_UP, free)
	else
		free()
	end
end

-- (waitLeft) Do the owners wait in the waiting area rather than stepping aside off the line? The line check asks,
-- because where a served cat's owner goes is not the same under the two.
function OwnerPickup.waitsLeft(): boolean
	return waitArea()
end

function OwnerPickup.waitingCount(): number
	return #waiting
end

-- Where the `index`th waiting owner (1 first) stands, from the spot their figure stood at the counter: off the line
-- sideways, facing the way they faced.
function OwnerPickup.asideAt(start: CFrame, index: number): CFrame
	local out = start * CFrame.Angles(0, CustomerLeave.SIDE * math.pi / 2, 0)
	local far = OwnerPickup.STEP_ASIDE + OwnerPickup.SPACING * (math.max(index, 1) - 1)
	return start + out.LookVector * far
end

-- (switch waitSeats) The seats of the WaitSeats build standing in this player's plot: each seat's place in order
-- (Seat1 first) and the frame they face along, or none when the switch is off or nothing is built.
local function seatPlaces(): ({ Vector3 }, CFrame?)
	local none: { Vector3 } = {}
	if not LiveFlags.isOn(WaitAreaRules.SEATS_FLAG) then
		return none, nil
	end
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	return HelperReturnRules.seatsIn(
		if plot then plot:FindFirstChild(CatalogueRules.FOLDER) else nil
	)
end

-- (switch helperHandOver, issue 3344) Tells the server which waiting place the customer of a helper took (0: they
-- stopped waiting), so the helper walks the clean cat to them. The player's own customers are not reported.
local function report(owner: Owner, spot: number)
	local helper = owner.helper
	if helper == nil or not LiveFlags.isOn(HelperReturnRules.FLAG) then
		return
	end
	local event = Remotes.folder():FindFirstChild(HelperReturnRules.REMOTE)
	if event and event:IsA("RemoteEvent") then
		(event :: RemoteEvent):FireServer(helper, spot)
	end
end

local function folder(): Folder
	local found = Workspace:FindFirstChild(OwnerPickup.FOLDER_NAME)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = OwnerPickup.FOLDER_NAME
	made.Parent = Workspace
	return made
end

local function figureAt(place: number): Model?
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local customers = if plot then plot:FindFirstChild(CUSTOMERS_FOLDER) else nil
	if customers == nil then
		return nil
	end
	for _, figure in customers:GetChildren() do
		if figure:IsA("Model") and figure:GetAttribute(PLACE_ATTRIBUTE) == place then
			return figure :: Model
		end
	end
	return nil
end

-- The cat's name the customer brought: the counter cat's, else the carrier cat's (its asset's Cat attribute).
local function kindOf(figure: Model): string?
	for _, item in figure:GetDescendants() do
		if item:IsA("Model") then
			local cat: unknown = item:GetAttribute("Cat")
			if type(cat) == "string" then
				return cat
			end
		end
	end
	return nil
end

-- The copy with no cat, no bar, nothing that collides, catches a ray, is tagged or runs.
local function strip(copy: Model)
	for _, d in copy:GetDescendants() do
		if d.Parent == nil then
			continue
		end
		if
			d:IsA("Model")
			and (
				d.Name == CounterRules.CAT_NAME
				or d.Name == "PackedCat"
				or d:GetAttribute("Cat") ~= nil
			)
		then
			d:Destroy()
			continue
		end
		for _, tag in CollectionService:GetTags(d) do
			CollectionService:RemoveTag(d, tag)
		end
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("ClickDetector")
			or d:IsA("BillboardGui")
			or d:IsA("Script")
			or d:IsA("LocalScript")
		then
			d:Destroy()
		end
	end
	for _, tag in CollectionService:GetTags(copy) do
		CollectionService:RemoveTag(copy, tag)
	end
	copy:SetAttribute(FILL_ATTRIBUTE, 1) -- a full heart: CustomerPose shows them happy
	copy:SetAttribute(PLACE_ATTRIBUTE, nil)
end

-- Puts the copy on `ground`: a flat one is told its ground and drawn by FlatFigures, another is moved whole.
local function put(copy: Model, ground: CFrame)
	if not FlatFigures.place(copy, ground) then
		copy:PivotTo(ground)
	end
end

-- (switch doorLeave, issue 3739) In the walk-in room a flat owner leaves through the door: they stand up from their
-- seat, walk across the lobby and out of the doorway (DoorLeaveRules.path), fade over the last leg on the street and
-- are gone. Reduced Motion: they fade where they stand. False when this does not apply (switch off, not the walk-in
-- room or not on the player's plot, or not a flat figure): the caller walks them off as before.
local function doorOut(copy: Model, sat: boolean?): boolean
	if
		not LiveFlags.isOn(DoorLeaveRules.FLAG)
		or not SpaLayout.inside()
		or not SpaLayout.onPlot(player)
	then
		return false
	end
	local ground = FlatFigures.groundOf(copy)
	if ground == nil then
		return false
	end
	local from = (ground :: CFrame).Position
	local seated = sat == true or copy:GetAttribute(WaitAreaRules.SEAT_ATTRIBUTE) ~= nil
	copy:SetAttribute(WaitAreaRules.SEAT_ATTRIBUTE, nil) -- (ownerSit) they stand up to go
	local still = Effects.reducedMotion()
	local door = SpaLayout.spot(SpaLayout.DOOR_SPOT, player)
	local points = DoorLeaveRules.path(from, door.Position, door.LookVector)
	local seconds = if still then CustomerLeave.STILL_FADE else DoorLeaveRules.seconds(from, points)
	local wait = if seated and not still then DoorLeaveRules.STAND_SECONDS else 0
	local began = os.clock()
	local looks: { Instance }? = nil
	local connection: RBXScriptConnection? = nil
	connection = RunService.PreRender:Connect(function()
		local t = os.clock() - began - wait
		if t >= seconds or copy.Parent == nil then
			if connection then
				connection:Disconnect()
				connection = nil
			end
			if not FlatFigures.destroy(copy) then
				copy:Destroy()
			end
			return
		end
		if t < 0 then
			return -- standing up from the seat
		end
		local seen = 0
		if still then
			seen = t / seconds
		else
			local spot, facing, fade = DoorLeaveRules.at(from, points, t)
			seen = fade
			put(
				copy,
				if facing
					then CFrame.lookAt(spot, spot + facing)
					else CFrame.new(spot) * ground.Rotation
			)
		end
		if seen > 0 then
			-- the figure, its carrier and the clean cat in it, gathered once as the fade starts
			local list = looks
			if list == nil then
				local made: { Instance } = {}
				for _, d in copy:GetDescendants() do
					if d:IsA("BasePart") or d:IsA("Decal") then
						table.insert(made, d)
					end
				end
				looks = made
				list = made
			end
			for _, item in list :: { Instance } do
				(item :: any).LocalTransparencyModifier = seen
			end
		end
	end)
	return true
end

-- The copy walks off happy and is gone: (doorLeave) out of the door in the walk-in room, else a flat one itself and
-- another as a copy of it (CustomerLeave). `sat`: they were on their seat until just now (its mark already gone).
local function walkOff(copy: Model, sat: boolean?)
	if doorOut(copy, sat) then
		return
	end
	if not FlatFigures.walkOff(copy, true) then
		pcall(CustomerLeave.leave, copy, true)
	end
end

-- Hides or shows the carrier on the copy's arm, on this device only (its parts' LocalTransparencyModifier).
local function veilHand(copy: Model, hidden: boolean)
	local carrier = copy:FindFirstChild(FlatFigures.CARRIER)
	if carrier == nil then
		return
	end
	for _, d in carrier:GetDescendants() do
		if d:IsA("BasePart") then
			(d :: BasePart).LocalTransparencyModifier = if hidden then 1 else 0
		elseif d:IsA("Decal") then
			(d :: Decal).LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

-- (oneCrate) Every part and decal of the carrier on the copy's arm.
local function handItems(copy: Model): { any }
	local items: { any } = {}
	local carrier = copy:FindFirstChild(FlatFigures.CARRIER)
	if carrier then
		for _, d in carrier:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				table.insert(items, d)
			end
		end
	end
	return items
end

-- (waitCarrier) The carrier on the floor goes and the one on the arm shows again.
local function pickUp(owner: Owner)
	local carrier = owner.carrier
	if carrier == nil then
		return
	end
	owner.carrier = nil
	carrier:Destroy()
	owner.copy:SetAttribute(EMPTY_HAND_ATTRIBUTE, owner.handWas)
	local seen = owner.handSeen
	if seen then
		owner.handSeen = nil
		WaitCarrierRules.showHand(seen)
	else
		veilHand(owner.copy, false)
	end
end

-- (waitCarrier) The owner at `stand` (facing their seat's way) sets their carrier on the floor in front of them: a
-- scenery copy of WaitCarrierRules.ASSET, while the one on their arm is hidden.
local function setDown(owner: Owner, stand: CFrame)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(WaitCarrierRules.ASSET) else nil
	if asset == nil or not asset:IsA("Model") or owner.carrier ~= nil then
		return
	end
	local carrier = (asset :: Model):Clone() :: Model
	carrier.Name = WaitCarrierRules.NAME
	for _, d in carrier:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	local at, look = WaitCarrierRules.place(stand.Position, stand.LookVector)
	carrier:PivotTo(CFrame.lookAt(at, at + look))
	carrier.Parent = folder()
	owner.carrier = carrier
	owner.handWas = owner.copy:GetAttribute(EMPTY_HAND_ATTRIBUTE)
	owner.copy:SetAttribute(EMPTY_HAND_ATTRIBUTE, true) -- the arm hangs down: nothing to hold
	if LiveFlags.isOn(WaitCarrierRules.ONE_FLAG) then
		-- (oneCrate) a wash that closes later puts LocalTransparencyModifier back, never this
		owner.handSeen = WaitCarrierRules.hideHand(handItems(owner.copy))
	else
		veilHand(owner.copy, true)
	end
end

local function leave(owner: Owner)
	local at = table.find(waiting, owner)
	if at then
		table.remove(waiting, at)
		report(owner, 0) -- (helperHandOver) nobody waits for that helper's cat now
		if apart() then
			hold(owner)
			letGo(owner)
		end
	end
	local stop = owner.stop
	if stop then
		stop() -- (waitLeft) a walk to the waiting spot ends here: walkOff moves them from now on
	end
	pickUp(owner) -- (waitCarrier) they take their carrier with them
	if owner.copy.Parent ~= nil then
		walkOff(owner.copy)
	end
end

-- (switch catBack, issue 1930) The cat taken last went back on the counter: its owner, the one who came to wait last,
-- is in the line again as the server's own figure, so the copy goes at once (no happy walk: nothing was washed).
function OwnerPickup.back()
	local owner: Owner? = nil
	for index = #waiting, 1, -1 do
		if waiting[index].helper == nil then -- (helperWait) a helper's customer is not the one put back
			owner = table.remove(waiting, index)
			break
		end
	end
	if owner == nil then
		return
	end
	local stop = owner.stop
	if stop then
		stop()
	end
	pickUp(owner)
	if owner.copy.Parent ~= nil then
		owner.copy:Destroy()
	end
end

-- (switch giveUpClear, issue 4170) The wash of a cat of `kind` was given up: its owner, who came to wait, stops
-- waiting now, so no seat stays taken by somebody whose cat is not being washed. `home`: the counter was full, so they
-- walk out with their carrier; else they are in the line again as the server's own figure and the copy goes at once.
function OwnerPickup.gaveUp(kind: string?, home: boolean)
	local Clear = require(Shared:WaitForChild("GiveUpClearRules")) :: any
	local at: number? = Clear.ownerOf(waiting, kind)
	local owner: Owner? = if at then waiting[at] else nil
	if owner == nil then
		return
	end
	if home then
		leave(owner)
		return
	end
	table.remove(waiting, at :: number)
	local stop = owner.stop
	if stop then
		stop()
	end
	pickUp(owner)
	if owner.copy.Parent ~= nil then
		owner.copy:Destroy()
	end
end

-- Steps the copy from `from` to `to` over STEP_SECONDS, turning out and back (Reduced Motion: there at once).
local function stepAside(copy: Model, from: CFrame, to: CFrame)
	if Effects.reducedMotion() then
		put(copy, to)
		return
	end
	local out = from * CFrame.Angles(0, CustomerLeave.SIDE * math.pi / 2, 0)
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.PreRender:Connect(function()
		local u = math.clamp((os.clock() - began) / OwnerPickup.STEP_SECONDS, 0, 1)
		if copy.Parent == nil or u >= 1 then
			if connection then
				connection:Disconnect()
			end
			if copy.Parent ~= nil then
				put(copy, to)
			end
			return
		end
		-- turn out over the first quarter, walk, turn back over the last quarter
		local turn = if u < 0.25 then u / 0.25 elseif u > 0.75 then (1 - u) / 0.25 else 1
		local walked = math.clamp((u - 0.1) / 0.8, 0, 1)
		local smooth = walked * walked * (3 - 2 * walked)
		local spot = from.Position:Lerp(to.Position, smooth)
		local facing = from.Rotation:Lerp(out.Rotation, turn)
		put(copy, CFrame.new(spot) * facing)
	end)
end

-- (waitLeft) Walks the copy from `from` through `points` and leaves it on `final`, facing as `final` does; on the way
-- it faces along each leg. Returns a function that ends the walk where it is, and the seconds it takes. Reduced
-- Motion: there at once.
local function walkTo(
	copy: Model,
	from: CFrame,
	points: { Vector3 },
	final: CFrame
): (() -> (), number)
	if Effects.reducedMotion() then
		put(copy, final)
		return function() end, 0
	end
	local start = Vector3.new(from.Position.X, final.Position.Y, from.Position.Z)
	local seconds = WaitAreaRules.seconds(start, points)
	local began = os.clock()
	local connection: RBXScriptConnection? = nil
	local function stop()
		local running = connection
		if running then
			running:Disconnect()
			connection = nil
		end
	end
	connection = RunService.PreRender:Connect(function()
		local t = os.clock() - began
		if copy.Parent == nil or t >= seconds then
			stop()
			if copy.Parent ~= nil then
				put(copy, final)
			end
			return
		end
		local spot, facing = WaitAreaRules.at(start, points, t)
		put(
			copy,
			if facing then CFrame.lookAt(spot, spot + facing) else CFrame.new(spot) * final.Rotation
		)
	end)
	return stop, seconds
end

-- (waitCarrier) Once the walk of `seconds` to `stand` is over the owner sets their carrier down there, if they are
-- still on that walk's place.
local function setDownAfter(owner: Owner, seconds: number, stand: CFrame)
	local spot, at, copy = owner.spot, owner.at, owner.copy
	task.delay(seconds, function()
		if
			table.find(waiting, owner)
			and owner.spot == spot
			and owner.at == at
			and copy.Parent ~= nil
		then
			setDown(owner, stand)
		end
	end)
end

type Places = { at: { Vector3 }, look: Vector3, seats: { Vector3 } }

-- (seatApart) Every place an owner can wait at now: in front of the seats (or the waiting spots with none built),
-- beside them, then the second row.
local function placesNow(): Places
	local seats, facing = seatPlaces()
	local inside = SpaLayout.inside()
	local first = SpaLayout.spot(WaitAreaRules.spotName(1, inside), player)
	local at: { Vector3 } = {}
	local look = first.LookVector
	if facing then
		look = facing.LookVector
		at = WaitAreaRules.seatSpots(seats, look, first.Position.Y)
	else
		for index = 1, WaitAreaRules.SPOTS do
			table.insert(at, SpaLayout.spot(WaitAreaRules.spotName(index, inside), player).Position)
		end
	end
	return { at = WaitAreaRules.withRow(at, look), look = look, seats = seats }
end

-- (seatApart) The places held by every owner but `owner`: where those waiting stand or go, and where those leaving
-- still are.
local function heldBy(owner: Owner): { Vector3 }
	local held: { Vector3 } = {}
	for _, list in { waiting, handing } do
		for _, other in list do
			local at = other.at
			if other ~= owner and at and other.copy:IsDescendantOf(Workspace) then
				table.insert(held, at)
			end
		end
	end
	return held
end

-- (seatApart) Sends the owner from `from` through `points` to place `spot`: at a seat they sit and set their carrier
-- down. A carrier already on the floor comes along.
local function goTo(owner: Owner, spot: number, places: Places, from: CFrame, points: { Vector3 })
	local stop = owner.stop
	if stop then
		stop()
	end
	pickUp(owner)
	local at = places.at[spot]
	local goal = CFrame.lookAt(at, at + places.look * Vector3.new(1, 0, 1))
	owner.spot = spot
	owner.at = at
	report(owner, spot)
	owner.copy:SetAttribute(WaitAreaRules.SEAT_ATTRIBUTE, places.seats[spot])
	local stopWalk, seconds = walkTo(owner.copy, from, points, goal)
	owner.stop = stopWalk
	if places.seats[spot] and LiveFlags.isOn(WaitCarrierRules.FLAG) then
		setDownAfter(owner, seconds, goal)
	end
end

-- (seatApart) Puts right who waits where: an owner whose place is gone (the seats changed) goes to the new one, and
-- one who stands takes a seat that came free.
local function settle()
	local places = placesNow()
	local seats = #places.seats
	if seats == 0 then
		return -- none built, or the build is being swapped this moment
	end
	local moves: { Owner } = {}
	for _, owner in waiting do
		local spot, at = owner.spot, owner.at
		if spot == nil or at == nil or owner.copy.Parent == nil then
			continue
		end
		local now = places.at[spot]
		if now == nil or (now - at).Magnitude > 0.1 then
			owner.at = nil -- their old place holds nobody up
			table.insert(moves, owner)
		elseif spot > seats then
			table.insert(moves, owner)
		end
	end
	for _, owner in moves do
		local stands = owner.at ~= nil
		local spot = WaitAreaRules.freePlace(
			places.at,
			heldBy(owner),
			if stands then nil else owner.spot,
			if stands then seats else nil
		)
		if spot == nil then
			if stands then
				continue
			end
			spot = #places.at
		end
		local from = FlatFigures.groundOf(owner.copy) or owner.copy:GetPivot()
		local to = places.at[spot :: number]
		goTo(
			owner,
			spot :: number,
			places,
			from,
			WaitAreaRules.hop(from.Position, to, places.look)
		)
	end
end

-- (seatApart) settle, over and over while anyone waits.
local function keepSettled()
	if settling then
		return
	end
	settling = true
	task.spawn(function()
		while #waiting > 0 and apart() and waitArea() do
			settle()
			task.wait(SETTLE_SECONDS)
		end
		settling = false
	end)
end

local function arrive(owner: Owner, start: CFrame, copy: Model)
	copy:PivotTo(start)
	copy.Parent = folder()
	FlatFigures.adopt(copy) -- (flatCustomers) drawn whole where it stands; from here on it is only told its ground
	table.insert(waiting, owner)
	local area = waitArea()
	-- (waitSeats) with seats built the owners wait at them: one place each, and never fewer than without
	local seats: { Vector3 }, seatFacing: CFrame? = {}, nil
	if area then
		seats, seatFacing = seatPlaces()
	end
	local most = if not area
		then OwnerPickup.MAX_WAITING
		elseif #seats > 0 then WaitAreaRules.most(#seats)
		else WaitAreaRules.SPOTS
	-- (helperWait, issue 2900) when too many wait, a helper's customer goes first (the oldest), never the player's own
	-- for one: a helper's customer who would push out a player's own walks off instead
	while #waiting > most do
		local out: Owner? = nil
		for _, other in waiting do
			if other.helper ~= nil then
				out = other
				break
			end
		end
		local going = out or (if owner.helper ~= nil then owner else waiting[1])
		leave(going)
		if going == owner then
			return
		end
	end
	owner.index = #waiting
	if area and apart() then
		local places = placesNow()
		local spot = WaitAreaRules.freePlace(places.at, heldBy(owner)) or #places.at
		goTo(
			owner,
			spot,
			places,
			start,
			WaitAreaRules.path(start.Position, start.LookVector, places.at[spot])
		)
		keepSettled()
	elseif area then
		local taken: { [number]: boolean } = {}
		for _, other in waiting do
			if other ~= owner and other.spot then
				taken[other.spot] = true
			end
		end
		for _, other in handing do
			if other.spot and other.copy:IsDescendantOf(Workspace) then
				taken[other.spot] = true -- (helperWait) still in their seat until they walk off
			end
		end
		local spot = WaitAreaRules.freeSpot(taken, most) or most
		owner.spot = spot
		report(owner, spot)
		local goal = SpaLayout.spot(WaitAreaRules.spotName(spot, SpaLayout.inside()), player)
		if seatFacing then
			local floor = goal.Position.Y
			local places = WaitAreaRules.seatSpots(seats, seatFacing.LookVector, floor)
			local at = places[math.min(spot, #places)]
			goal = CFrame.lookAt(at, at + seatFacing.LookVector * Vector3.new(1, 0, 1))
			-- for a sitting pose (Motion-FX): the seat this owner stands at, nil for one who stands beside the seats
			copy:SetAttribute(WaitAreaRules.SEAT_ATTRIBUTE, seats[spot])
		end
		local stopWalk, seconds = walkTo(
			copy,
			start,
			WaitAreaRules.path(start.Position, start.LookVector, goal.Position),
			goal
		)
		owner.stop = stopWalk
		if seatFacing and LiveFlags.isOn(WaitCarrierRules.FLAG) and spot <= #seats then
			-- (waitCarrier) at their seat they set the carrier down; one beside the seats keeps it on the arm
			setDownAfter(owner, seconds, goal)
		end
	else
		stepAside(copy, start, OwnerPickup.asideAt(start, owner.index))
	end
	task.delay(OwnerPickup.WAIT_SECONDS, function()
		if table.find(waiting, owner) then
			leave(owner)
		end
	end)
end

-- Called as the player asks for the cat at line place `place`: copies that customer now, while they still hold it,
-- and shows the copy the moment the server takes their figure away.
local function copyOwner(place: number, helper: string?)
	local figure = figureAt(place)
	if figure == nil then
		return
	end
	local real = figure :: Model
	local ok, made = false, nil :: Model?
	if FlatFigures.has(real) then
		-- a fresh build of the same customer, unposed: a clone of a drawn figure would keep this frame's pose as its rest
		local Line = require(
			Client:WaitForChild("Controllers"):WaitForChild("CustomerLineController")
		) :: any
		ok, made = pcall(Line.twinOf, real)
	else
		local wasArchivable = real.Archivable
		real.Archivable = true
		CustomerMotion.atRest(real, function()
			ok, made = pcall(function(): Model?
				return real:Clone() :: Model
			end)
		end)
		real.Archivable = wasArchivable
	end
	local cloned: Model? = if ok then made else nil
	if cloned == nil then
		return
	end
	local copy = cloned :: Model
	strip(copy)
	local owner: Owner =
		{ copy = copy, kind = kindOf(real), since = os.clock(), index = 0, helper = helper }
	local last = FlatFigures.groundOf(real) or real:GetPivot()
	local done = false
	local hook: { connection: RBXScriptConnection? } = {}
	local function unhook()
		local connection = hook.connection
		if connection then
			connection:Disconnect()
		end
	end
	hook.connection = real.AncestryChanged:Connect(function()
		if done then
			return
		end
		if not real:IsDescendantOf(Workspace) then
			done = true
			unhook()
			if isOn() then
				arrive(owner, last, copy) -- the server took the figure: the copy stands where it stood
			else
				copy:Destroy()
			end
		end
	end)
	-- the line moving up changes the place; that is the take landing too
	task.spawn(function()
		local began = os.clock()
		while not done and os.clock() - began < TAKE_SECONDS do
			task.wait(0.1)
			if done then
				return
			end
			-- the cat in the player's arms is the take landing: with lineReuse the figure can stay, redrawn for someone
			-- else (a customer ahead leaving only moves this one up, so the place alone says nothing: Review-QA on #1312)
			-- (helperWait) a helper's take lands when the figure is marked leaving: no cat comes to the player's arms
			local landed = if helper == nil
				then player:GetAttribute(CarryRules.ATTRIBUTE) == CarryRules.ARMS
				else real:GetAttribute(LEAVING_ATTRIBUTE) == true
			if landed and real:IsDescendantOf(Workspace) then
				done = true
				unhook()
				arrive(owner, last, copy)
				return
			end
			if real.Parent ~= nil then
				last = FlatFigures.groundOf(real) or real:GetPivot()
			end
		end
		if not done then
			done = true
			unhook()
			copy:Destroy() -- the take was refused: they still stand in the line
		end
	end)
end

function OwnerPickup.expect(place: number)
	if not isOn() then
		return
	end
	copyOwner(place)
end

-- (switch helperWait) Helper `id` takes the customer at line place `place`: told before the server takes the figure
-- away, so the copy is made while they still stand there. Only where the waiting area is: elsewhere they leave as
-- before.
function OwnerPickup.helperTake(id: string, place: number)
	if not isOn() or not LiveFlags.isOn(OwnerPickup.HELPER_FLAG) or not waitArea() then
		return
	end
	copyOwner(place, id)
end

-- The clean cat sits in `carrier`: its sitting model, or none when that is missing. True when it was seated.
local function seatIn(carrier: Instance?, kind: string?): boolean
	local seat = if carrier then carrier:FindFirstChild("CatSeat", true) else nil
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if
		carrier == nil
		or seat == nil
		or not seat:IsA("Attachment")
		or assets == nil
		or kind == nil
	then
		return false
	end
	local model = assets:FindFirstChild(`CleanACat_Cat_{kind}_Sit`)
		or assets:FindFirstChild(`CleanACat_Cat_{kind}`)
	if model == nil or not model:IsA("Model") then
		return false
	end
	local holder = carrier :: Instance
	local cat = (model :: Model):Clone()
	local scale = holder:GetAttribute("CatScale")
	cat:ScaleTo(if type(scale) == "number" and scale > 0 then scale else 0.8)
	cat:PivotTo((seat :: Attachment).WorldCFrame)
	for _, d in cat:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
	cat.Name = "PackedCat"
	cat.Parent = holder
	return true
end

-- The clean cat sits in the owner's carrier on their arm.
local function seatCat(copy: Model, kind: string?)
	if seatIn(copy:FindFirstChild("Carrier", true), kind) then
		FlatFigures.refit(copy) -- (flatCustomers) the cat rides the arm with the carrier
	end
end

-- (waitCarrier) The clean cat walks straight to the seated owner's carrier on the floor, curls up in it, and the
-- owner picks it up and walks out. Past STUCK_SECONDS the cat is put in the carrier wherever its walk is.
local function meetAtCarrier(owner: Owner, carrier: Model, cat: Model, kind: string?)
	local pivot = carrier:GetPivot()
	local stop = WaitCarrierRules.catStop(pivot.Position, pivot.LookVector)
	local to = CFrame.lookAt(stop, Vector3.new(pivot.X, stop.Y, pivot.Z))
	local done = false
	local function curl()
		if done then
			return
		end
		done = true
		if owner.copy.Parent == nil or owner.carrier ~= carrier then
			letGo(owner)
			return
		end
		Effects.burst("bowHearts", pivot.Position + Vector3.new(0, 2.5, 0))
		seatIn(carrier, owner.kind or kind)
		local copy = owner.copy
		task.delay(WaitCarrierRules.CURL_SECONDS, function()
			letGo(owner)
			if not copy:IsDescendantOf(Workspace) then
				return
			end
			pickUp(owner)
			seatCat(copy, owner.kind or kind)
			local sat = copy:GetAttribute(WaitAreaRules.SEAT_ATTRIBUTE) ~= nil
			copy:SetAttribute(WaitAreaRules.SEAT_ATTRIBUTE, nil) -- (ownerSit) they stand up to go
			walkOff(copy, sat)
		end)
	end
	CatWalkOut.play(cat, to, curl)
	task.delay(WaitCarrierRules.STUCK_SECONDS, curl)
end

-- Walks the tub cat to the owner waiting for it (the same cat's name, else the one waiting longest). False when no
-- owner waits, so the caller walks it out as before.
function OwnerPickup.meet(cat: Model, kind: string?): boolean
	if not isOn() then
		return false
	end
	local found: Owner? = nil
	for _, owner in waiting do
		if
			owner.copy.Parent ~= nil
			and owner.helper == nil
			and kind ~= nil
			and owner.kind == kind
		then
			found = owner
			break
		end
	end
	if found == nil then
		for _, owner in waiting do
			if owner.copy.Parent ~= nil and owner.helper == nil then
				found = owner
				break
			end
		end
	end
	if found == nil then
		return false
	end
	local owner = found :: Owner
	local at = table.find(waiting, owner)
	if at then
		table.remove(waiting, at) -- no other cat walks to them
	end
	local floorCarrier = owner.carrier
	if
		floorCarrier ~= nil
		and WaitCarrierRules.metAtCarrier(
			LiveFlags.isOn(WaitCarrierRules.FLAG),
			floorCarrier.Parent ~= nil
		)
	then
		if apart() then
			hold(owner) -- they sit there until their cat is in the carrier
		end
		meetAtCarrier(owner, floorCarrier, cat, kind)
		return true
	end
	local stand = owner.copy:GetPivot()
	if owner.spot ~= nil and waitArea() then
		if apart() then
			hold(owner)
			letGo(owner)
		end
		-- (waitLeft) they come to the entrance for their cat: the cat walks out through the door as it always did
		local stop = owner.stop
		if stop then
			stop()
		end
		local from = FlatFigures.groundOf(owner.copy) or stand
		stand = SpaLayout.spot(WaitAreaRules.PICKUP_SPOT, player)
		local stopWalk, seconds = walkTo(owner.copy, from, { stand.Position }, stand)
		owner.stop = stopWalk
		owner.arriveAt = os.clock() + seconds
	end
	local floor = SpaLayout.spot("SpotQueue1", player).Position.Y
	local meetAt = stand.Position + stand.LookVector * OwnerPickup.MEET_GAP
	local to =
		CFrame.lookAt(Vector3.new(meetAt.X, floor, meetAt.Z), Vector3.new(stand.X, floor, stand.Z))
	-- The cat is out and waiting: the owner takes it, hearts go up and they leave.
	local function met()
		if owner.copy.Parent == nil then
			return
		end
		local stop = owner.stop
		if stop and owner.spot ~= nil then
			stop() -- (waitLeft) the cat is here: they stand at the pickup end now
			put(owner.copy, stand)
		end
		Effects.burst("bowHearts", stand.Position + Vector3.new(0, 3, 0))
		seatCat(owner.copy, owner.kind or kind)
		local copy = owner.copy
		task.delay(OwnerPickup.HAND_PAUSE, function()
			if copy:IsDescendantOf(Workspace) then
				walkOff(copy)
			end
		end)
	end
	CatWalkOut.play(cat, to, function()
		-- (waitLeft) An owner still on their way keeps walking: the cat waits where it stands until they arrive.
		-- Ending their walk the moment the cat was out read as a jump of about 9 studs toward the door
		-- (Sync-Agent on dev, 2026-12-07).
		local left = (owner.arriveAt or 0) - os.clock()
		if left > 0.05 then
			task.delay(left, met)
		else
			met()
		end
	end)
	return true
end

-- (switch helperWait) Helper `id`'s wash is done and they carry the cat back over `seconds`: then the customer waiting
-- for it (that helper's, the same cat's name first, else the one waiting longest) takes it home. With their carrier on
-- the floor (waitCarrier) the cat curls up in it, they pick it up and walk out; otherwise it goes in the carrier on
-- their arm and they walk out. They stay where they wait: the helper's own walk is the cat's way back.
function OwnerPickup.helperBack(id: string, seconds: number, kind: string?)
	local found: Owner? = nil
	for _, owner in waiting do
		if owner.helper == id and owner.copy.Parent ~= nil then
			if found == nil or (kind ~= nil and owner.kind == kind and found.kind ~= kind) then
				found = owner
			end
		end
	end
	if found == nil then
		return
	end
	local owner = found :: Owner
	local at = table.find(waiting, owner)
	if at then
		table.remove(waiting, at) -- no other cat comes to them
	end
	hold(owner) -- their seat stays held until they walk off (issue 2900)
	local function release()
		letGo(owner)
	end
	local wait = if seconds == seconds then math.clamp(seconds, 0, 30) else 0
	task.delay(wait, function()
		local copy = owner.copy
		if not copy:IsDescendantOf(Workspace) then
			release()
			return
		end
		local stop = owner.stop
		if stop then
			stop() -- a walk to their seat still going ends where it is
			owner.stop = nil
		end
		local carrier = owner.carrier
		if
			carrier ~= nil
			and WaitCarrierRules.metAtCarrier(
				LiveFlags.isOn(WaitCarrierRules.FLAG),
				carrier.Parent ~= nil
			)
		then
			Effects.burst("bowHearts", carrier:GetPivot().Position + Vector3.new(0, 2.5, 0))
			seatIn(carrier, owner.kind or kind)
			task.delay(WaitCarrierRules.CURL_SECONDS, function()
				release()
				if not copy:IsDescendantOf(Workspace) then
					return
				end
				pickUp(owner)
				seatCat(copy, owner.kind or kind)
				local sat = copy:GetAttribute(WaitAreaRules.SEAT_ATTRIBUTE) ~= nil
				copy:SetAttribute(WaitAreaRules.SEAT_ATTRIBUTE, nil) -- (ownerSit) they stand up to go
				walkOff(copy, sat)
			end)
			return
		end
		local stand = FlatFigures.groundOf(copy) or copy:GetPivot()
		Effects.burst("bowHearts", stand.Position + Vector3.new(0, 3, 0))
		pickUp(owner)
		seatCat(copy, owner.kind or kind)
		task.delay(OwnerPickup.HAND_PAUSE, function()
			release()
			if copy:IsDescendantOf(Workspace) then
				local sat = copy:GetAttribute(WaitAreaRules.SEAT_ATTRIBUTE) ~= nil
				copy:SetAttribute(WaitAreaRules.SEAT_ATTRIBUTE, nil)
				walkOff(copy, sat)
			end
		end)
	end)
end

return OwnerPickup
