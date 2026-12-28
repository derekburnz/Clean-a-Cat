--!strict
-- StationService: the stations a player has built stand in that player's own plot (SpaLayout.STATIONS), where
-- everyone on the street can see them through the open front. Before a station is built its spot holds the
-- build pad (SpaLayout.PAD_ASSET) with the station's name and price. The VIP Room's door shows locked, then a
-- building site while its build runs, and goes once it is built. The builder kitten (hard hat, hammer, toolbox)
-- stands by the builder board; while a station builds it has the attribute Building and the toolbox EndsAt, for
-- Motion-FX and the countdown. Redrawn when the save loads, when a build starts or finishes (BuildService calls
-- StationService.refresh), when the street is placed again and when the switch changes. Cleared when the owner
-- leaves, so the next player in that slot starts empty.
-- With tubBuilds on (issue 515, tuning build.VipRoom.effect), the built VIP Room itself (VipRules.AREA_ASSET) stands at
-- the door's spot, and the special cats the player has washed sit on its seats as residents (VipRules.residents);
-- SpaService calls StationService.refresh when a special cat is washed for the first time. The Garden (GardenRules)
-- stands behind the back door the same way: its locked gate, its building site, then the garden itself, where the
-- pets in the player's pen play while the switch pets is on too; PetService calls StationService.refreshGarden after
-- every change to the pets.
-- Behind the LiveFlags switch `stations`, off by default. Stations change nothing on the server: the pay bonus
-- is BuildRules', and the client's dry step (ScrubController) only reads the Blow Dryer model placed here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuilderAwayRules = require(Shared:WaitForChild("BuilderAwayRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local ExpeditionRules = require(Shared:WaitForChild("ExpeditionRules"))
local GardenRules = require(Shared:WaitForChild("GardenRules"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))
local VipRules = require(Shared:WaitForChild("VipRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local FLAG = "stations"
local LABEL_COLOR = Color3.fromRGB(90, 70, 110)

local StationService = {}

local NO_PADS_FLAG = "noBuildPads" -- (issue 1387) unbuilt stations draw no build pad; offered in the Build window only

local warned: { [string]: boolean } = {}
local drawnHooks: { (player: Player, folder: Folder) -> () } = {}
-- (builderAway, issue 2493) per plot slot: whether builds ran at its last draw, and how long the builder stays on
local builderStates: { [number]: BuilderAwayRules.State } = {}

local function missing(name: string)
	if not warned[name] then
		warned[name] = true
		warn(`[StationService] {name} is missing from ReplicatedStorage.Assets`)
	end
end

local function anchorAll(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			(descendant :: BasePart).Anchored = true
		end
	end
end

-- Moves `model` so its attachment `name` lands on `target`. False when it has no such attachment.
local function alignTo(model: Model, name: string, target: CFrame): boolean
	local attachment = model:FindFirstChild(name, true)
	if attachment == nil or not attachment:IsA("Attachment") then
		return false
	end
	local offset = (attachment :: Attachment).WorldCFrame:Inverse() * model:GetPivot()
	model:PivotTo(target * offset)
	return true
end

local function attachmentIn(model: Model, name: string): Attachment?
	local found = model:FindFirstChild(name, true)
	return if found and found:IsA("Attachment") then found :: Attachment else nil
end

-- The builder kitten by the board, with its hat, hammer and toolbox, all in `folder`. With humanBuilder (issue 891)
-- the human builder stands there instead, his hard hat on his head already, with the same hammer and toolbox; the
-- kitten while his model is not in the game. (builderAway, issue 2493) Neither is drawn while `shown` is false: no
-- build or upgrade runs or waits, so nobody stands idle by the board.
local function drawKitten(
	folder: Folder,
	assets: Instance,
	slot: number,
	running: BuildRules.Build?,
	shown: boolean
)
	-- (buildInstant, issue 4733) builds take no time: nobody is at work anywhere
	if not shown or BuildRules.allNow(LiveFlags.isOn) then
		return
	end
	local humanAsset = if LiveFlags.isOn(SpaLayout.BUILDER_FLAG)
		then assets:FindFirstChild(SpaLayout.BUILDER_ASSET)
		else nil
	local human = humanAsset ~= nil and humanAsset:IsA("Model")
	local kittenAsset = if human
		then humanAsset
		else assets:FindFirstChild("CleanACat_NPC_BuilderKitten")
	if kittenAsset == nil or not kittenAsset:IsA("Model") then
		return
	end
	local spot = SpaLayout.slotSpot(SpaLayout.BUILDER_SPOT, slot)
	local kitten = (kittenAsset :: Model):Clone() :: Model
	kitten.Name = if human then "Builder" else "BuilderKitten"
	kitten:PivotTo(
		spot * CFrame.new(if human then SpaLayout.BUILDER_OFFSET else SpaLayout.KITTEN_OFFSET)
	)
	kitten:SetAttribute("Building", running ~= nil)
	anchorAll(kitten)
	local hatSlot = if human then nil else attachmentIn(kitten, "HatSlot")
	local hatAsset = assets:FindFirstChild("CleanACat_Prop_HardHat")
	if hatSlot and hatAsset and hatAsset:IsA("Model") then
		local hat = (hatAsset :: Model):Clone() :: Model
		hat.Name = "HardHat"
		if alignTo(hat, "HatSlot", hatSlot.WorldCFrame) then
			anchorAll(hat)
			hat.Parent = kitten
		else
			hat:Destroy()
		end
	end
	local grip = attachmentIn(kitten, "HammerGrip")
	local hammerAsset = assets:FindFirstChild("CleanACat_Prop_Hammer")
	if grip and hammerAsset and hammerAsset:IsA("Model") then
		local hammer = (hammerAsset :: Model):Clone() :: Model
		hammer.Name = "Hammer"
		if alignTo(hammer, "Grip", grip.WorldCFrame) then
			anchorAll(hammer)
			hammer.Parent = kitten
		else
			hammer:Destroy()
		end
	end
	kitten.Parent = folder
	local toolboxAsset = assets:FindFirstChild("CleanACat_Prop_Toolbox")
	if toolboxAsset and toolboxAsset:IsA("Model") then
		local toolbox = (toolboxAsset :: Model):Clone() :: Model
		toolbox.Name = "Toolbox"
		toolbox:PivotTo(spot * CFrame.new(SpaLayout.TOOLBOX_OFFSET))
		if running then
			toolbox:SetAttribute("EndsAt", running.endsAt)
		end
		anchorAll(toolbox)
		toolbox.Parent = folder
	end
end

-- The signs of running room builds (the VIP Room's and the Garden's sites), whose second line counts down
-- (issue 679): each label with its title and the build's end (os.time). A strong table: a weak one on Instances can
-- lose a label that still exists (Review-QA, #679), so a sign drops out only when it is destroyed.
local countdowns: { [TextLabel]: { title: string, endsAt: number } } = {}

-- A name and a second line on the model's Screen part's front.
local function label(pad: Model, title: string, line: string): TextLabel?
	local screen = pad:FindFirstChild("Screen", true)
	if screen == nil or not screen:IsA("BasePart") then
		return nil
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
	return text
end

-- A running room build's sign: the title over the time left, kept up to date by the countdown loop.
local function buildingLabel(model: Model, title: string, endsAt: number)
	local text = label(model, title, BuildRules.leftText(endsAt - os.time()))
	if text then
		countdowns[text] = { title = title, endsAt = endsAt }
		text.Destroying:Once(function()
			countdowns[text] = nil
		end)
	end
end

local function clear(plot: Model)
	local old = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	if old then
		old:Destroy()
	end
end

-- Draws stations, pads, the kitten and the VIP door in plot `slot` from a save's `stations` and `builds`.
-- A resident: the special cat's light sitting twin, else its sitting model, else its plain one (VipRules.residentModel),
-- with no scripts, anchored and not in the way, on seat `seat` at `scale`.
local function seatResident(area: Model, kind: string, seat: number, scale: number)
	local spot = attachmentIn(area, `{VipRules.SEAT_PREFIX}{seat}`)
	local name = VipRules.residentModel(kind, function(asset: string): boolean
		local found = AssetStashService.find(asset)
		return found ~= nil and found:IsA("Model")
	end)
	local base = if name then AssetStashService.find(name) else nil
	if spot == nil or base == nil or not base:IsA("Model") then
		return
	end
	local cat = (base :: Model):Clone() :: Model
	cat.Name = `Resident_{kind}`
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
	cat:SetAttribute(VipRules.RESIDENT_ATTRIBUTE, seat)
	cat:SetAttribute("Cat", kind)
	cat:ScaleTo(scale)
	cat:PivotTo((spot :: Attachment).WorldCFrame)
	cat.Parent = area
end

-- The built VIP Room at the door's spot, with the player's washed special cats on its seats.
local function drawVipRoom(folder: Folder, assets: Instance, slot: number, index: any?)
	local asset = assets:FindFirstChild(VipRules.AREA_ASSET)
	if asset == nil or not asset:IsA("Model") then
		if not warned[VipRules.AREA_ASSET] then
			warned[VipRules.AREA_ASSET] = true
			warn(`[StationService] {VipRules.AREA_ASSET} is missing from ReplicatedStorage.Assets`)
		end
		return
	end
	local area = (asset :: Model):Clone() :: Model
	area.Name = VipRules.AREA_NAME
	area:SetAttribute("Built", true)
	area:PivotTo(SpaLayout.slotSpot(SpaLayout.VIP_SPOT, slot))
	anchorAll(area)
	if type(index) == "table" then
		local seats = VipRules.seatCount(area:GetAttribute(VipRules.SEATS_ATTRIBUTE))
		local scale = VipRules.scale(area:GetAttribute(VipRules.SCALE_ATTRIBUTE))
		for seat, kind in VipRules.residents(index, seats) do
			seatResident(area, kind, seat, scale)
		end
	end
	area.Parent = folder
end

-- A pet in the garden: its model at its star, with no scripts, anchored and not in the way, on spot `spot`.
local function seatGardenPet(garden: Model, assets: Instance, pet: GardenRules.Seated, spot: number)
	local at = attachmentIn(garden, GardenRules.spotName(spot))
	local base = assets:FindFirstChild(`CleanACat_Pet_{pet.kind}`)
	if at == nil or base == nil or not base:IsA("Model") then
		return
	end
	local model = (base :: Model):Clone() :: Model
	model.Name = `GardenPet{spot}`
	for _, piece in model:GetDescendants() do
		local level = piece:GetAttribute("StarLevel")
		local aboveStar = piece:IsA("Model") and type(level) == "number" and level > pet.star
		if aboveStar or piece:IsA("Script") or piece:IsA("LocalScript") then
			piece:Destroy()
		elseif piece:IsA("BasePart") then
			local part = piece :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	model:SetAttribute(GardenRules.PET_ATTRIBUTE, spot)
	model:SetAttribute("Pet", pet.kind)
	model:ScaleTo(GardenRules.PET_SCALE)
	model:PivotTo((at :: Attachment).WorldCFrame)
	model.Parent = garden
end

-- (switch hotelPets) The ids of the save's pets asleep in the Cat Hotel: they are in their rooms, not the garden.
local function petsAway(save: any): { [number]: boolean }
	local hotel = save.hotel
	local out =
		HotelRules.away(HotelRules.cleanStays(if type(hotel) == "table" then hotel.stays else nil))
	-- (hotelExpeditions) a pet on an expedition is away too, until its crew checks in. Only while the switch is on: off
	-- for rollback, a crew cannot check in, so its pets are home again rather than locked out (issue 3565)
	if ExpeditionRules.on(LiveFlags.isOn) then
		for id in ExpeditionRules.away(ExpeditionRules.clean(save.expeditions)) do
			out[id] = true
		end
	end
	return out
end

-- The pets in the finished garden, drawn again from `pets` (the save's), less those `away`.
local function drawGardenPets(
	garden: Model,
	assets: Instance,
	pets: any,
	away: { [number]: boolean }?
)
	for _, child in garden:GetChildren() do
		if child:GetAttribute(GardenRules.PET_ATTRIBUTE) ~= nil then
			child:Destroy()
		end
	end
	if type(pets) ~= "table" then
		return
	end
	local spots = GardenRules.spotCount(garden:GetAttribute(GardenRules.SPOTS_ATTRIBUTE))
	for spot, pet in GardenRules.pets(pets, spots, away) do
		seatGardenPet(garden, assets, pet, spot)
	end
end

-- (tubBuilds) The Garden at the back door: the locked gate, the building site while its build runs, then the garden.
-- (catHotel) At the side yard spot it uses the side yard looks (HotelRules.GARDEN_*_ASSET).
local function drawGarden(
	folder: Folder,
	assets: Instance,
	slot: number,
	save: { stations: any, pets: any? },
	running: { [string]: BuildRules.Build },
	isOn: (flag: string) -> boolean,
	spot: string
)
	local side = spot == HotelRules.GARDEN_SPOT
	local item = BuildRules.item(GardenRules.ID, isOn)
	if item == nil then
		return
	end
	local build = BuildRules.buildOf(running, GardenRules.ID)
	local building = build ~= nil
	local built = save.stations[GardenRules.ID] == true
	local assetName = if built
		then (if side then HotelRules.GARDEN_AREA_ASSET else GardenRules.AREA_ASSET)
		elseif building then (if side
			then HotelRules.GARDEN_BUILDING_ASSET
			else GardenRules.BUILDING_ASSET)
		else (if side then HotelRules.GARDEN_LOCKED_ASSET else GardenRules.LOCKED_ASSET)
	local asset = assets:FindFirstChild(assetName)
	if asset == nil or not asset:IsA("Model") then
		if not warned[assetName] then
			warned[assetName] = true
			warn(`[StationService] {assetName} is missing from ReplicatedStorage.Assets`)
		end
		return
	end
	local model = (asset :: Model):Clone() :: Model
	model.Name = if built then GardenRules.AREA_NAME else GardenRules.ID
	model:SetAttribute("Built", built)
	if building and build then
		model:SetAttribute("EndsAt", build.endsAt)
	end
	model:PivotTo(SpaLayout.slotSpot(spot, slot))
	anchorAll(model)
	if not built then
		if building and build then
			buildingLabel(model, item.name, build.endsAt)
		else
			label(model, item.name, `{item.price} coins`)
		end
	elseif isOn(CrateRules.FLAG) then
		drawGardenPets(model, assets, save.pets, petsAway(save))
	end
	model.Parent = folder
end

-- (buildInstant, issue 4733; Derek: "remove the ... construction areas from the game") The locked back door as a plain
-- shut door: its caution tape, sawhorse, planks, paint pots and cone go. The door, its frame and its barrier stay.
local function plainDoor(door: Model)
	if not BuildRules.allNow(LiveFlags.isOn) then
		return
	end
	for _, child in door:GetChildren() do
		if string.sub(child.Name, -#ExpansionRules.SITE_SUFFIX) == ExpansionRules.SITE_SUFFIX then
			child:Destroy()
		end
	end
end

-- (expansionDoor) The back door: the building site while locked, the open door once unlocked (issue 1041).
local function drawBackDoor(folder: Folder, assets: Instance, slot: number, unlocked: boolean)
	local assetName = if unlocked then ExpansionRules.OPEN_ASSET else ExpansionRules.LOCKED_ASSET
	local asset = assets:FindFirstChild(assetName)
	if asset == nil or not asset:IsA("Model") then
		if not warned[assetName] then
			warned[assetName] = true
			warn(`[StationService] {assetName} is missing from ReplicatedStorage.Assets`)
		end
		return
	end
	local model = (asset :: Model):Clone() :: Model
	model.Name = ExpansionRules.MODEL_NAME
	if not unlocked then
		plainDoor(model)
	end
	model:SetAttribute(ExpansionRules.ATTRIBUTE, unlocked)
	model:PivotTo(SpaLayout.slotSpot(ExpansionRules.SPOT, slot))
	anchorAll(model)
	model.Parent = folder
end

-- (catHotel) A child model of the hotel whose name ends with `suffix`, or nil.
local function decor(hotel: Model, suffix: string): Model?
	for _, child in hotel:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, -#suffix) == suffix then
			return child :: Model
		end
	end
	return nil
end

-- (catHotel, issue 1049) The back door and the Cat Hotel behind it: the locked door with the hotel's price, the
-- building look with its countdown while the CatHotel build runs, then the open door and the hotel, with rooms 3 and 4
-- roped off until built and their building look only while each builds. The guests are HotelService's.
local function drawHotel(
	folder: Folder,
	assets: Instance,
	slot: number,
	save: { stations: any, expansionUnlocked: any? },
	running: { [string]: BuildRules.Build },
	isOn: (flag: string) -> boolean
)
	local open = HotelRules.open(save.stations, save.expansionUnlocked == true)
	local item = BuildRules.item(HotelRules.ID, isOn) :: BuildRules.Item
	local build = BuildRules.buildOf(running, HotelRules.ID)
	local building = not open and build ~= nil
	local doorName = if open
		then ExpansionRules.OPEN_ASSET
		elseif building then HotelRules.DOOR_BUILDING_ASSET
		else ExpansionRules.LOCKED_ASSET
	local door = assets:FindFirstChild(doorName)
	if door == nil or not door:IsA("Model") then
		missing(doorName)
	else
		local model = (door :: Model):Clone() :: Model
		model.Name = ExpansionRules.MODEL_NAME
		model:SetAttribute(ExpansionRules.ATTRIBUTE, open)
		if building and build then
			model:SetAttribute("EndsAt", build.endsAt)
			buildingLabel(model, item.name, build.endsAt)
		elseif not open then
			plainDoor(model)
			label(model, item.name, `{item.price} coins`)
		end
		model:PivotTo(SpaLayout.slotSpot(ExpansionRules.SPOT, slot))
		anchorAll(model)
		model.Parent = folder
	end
	if not open then
		return
	end
	-- (hotelBig, issue 1860) the bigger hotel on a plot with the yard for it, once its model is in Assets
	-- (hotelWing, issue 1987) or the wing, the whole back of the building, where it stands
	local areaName = HotelRules.areaAsset(HotelRules.bigHere(isOn), function(name: string): boolean
		local found = assets:FindFirstChild(name)
		return found ~= nil and found:IsA("Model")
	end, HotelRules.wingHere(isOn), HotelRules.playHere(isOn))
	local area = assets:FindFirstChild(areaName)
	if area == nil or not area:IsA("Model") then
		missing(areaName)
		return
	end
	local hotel = (area :: Model):Clone() :: Model
	hotel.Name = HotelRules.AREA_NAME
	hotel:SetAttribute("Built", true)
	for room = HotelRules.START_ROOMS + 1, HotelRules.MAX_ROOMS do
		local id = HotelRules.ROOM_BUILDS[room]
		local roomBuild = BuildRules.buildOf(running, id)
		local roomBuilding = roomBuild ~= nil
		local built = save.stations[id] == true
		local lock = decor(hotel, string.format(HotelRules.LOCK_DECOR, room))
		local site = decor(hotel, string.format(HotelRules.BUILD_DECOR, room))
		if lock and (built or roomBuilding) then
			lock:Destroy()
		end
		if site then
			if roomBuilding and roomBuild then
				site:SetAttribute("EndsAt", roomBuild.endsAt)
				buildingLabel(site, BuildRules.ITEMS[id].name, roomBuild.endsAt)
			else
				site:Destroy()
			end
		end
	end
	hotel:PivotTo(SpaLayout.slotSpot(ExpansionRules.SPOT, slot))
	anchorAll(hotel)
	hotel.Parent = folder
end

local function drawInto(
	plot: Model,
	slot: number,
	assets: Instance,
	save: {
		stations: any,
		builds: any,
		index: any?,
		pets: any?,
		expansionUnlocked: any?,
	},
	isOn: (flag: string) -> boolean,
	builderShown: boolean?
)
	local folder = Instance.new("Folder")
	folder.Name = SpaLayout.STATIONS_FOLDER
	for _, entry in SpaLayout.STATIONS do
		-- a station with its own switch (the Bubble Bath, the Pawdicure; #267) stands, or waits as a pad, only
		-- while that switch is on
		-- (tubBuilds) the tubs, and the old stations that leave for them, by BuildRules.shown
		if not BuildRules.shown(entry.id, isOn) then
			continue
		end
		-- (switch spaTidy, issue 1756) an extra tub draws nothing by itself: the helper's own stand is the
		-- helper-size tub, and it comes with the helper (WorkerService)
		if SpaLayout.tidyHides(entry.id, isOn(SpaLayout.TIDY_FLAG)) then
			continue
		end
		local built = save.stations[entry.id] == true
		-- (switch noBuildPads, Derek 2026-11-30: "dont show these juts in the build menu only") an unbuilt station
		-- leaves its spot empty: no pad, sign, cones or planks; the Build window offers it
		if not built and isOn(NO_PADS_FLAG) then
			continue
		end
		local assetName = if built then entry.asset else SpaLayout.PAD_ASSET
		-- (switch tubLook) a built tub is made of the spa's tub look: tin until the Tub look line's first step
		if built and entry.asset == TubLookRules.BASE_ASSET and isOn(TubLookRules.FLAG) then
			assetName = TubLookRules.asset(
				TubLookRules.look(save.stations),
				function(name: string): boolean
					return (assets :: Instance):FindFirstChild(name) ~= nil
				end
			)
		end
		local asset = (assets :: Instance):FindFirstChild(assetName)
		if asset == nil or not asset:IsA("Model") then
			if not warned[assetName] then
				warned[assetName] = true
				warn(`[StationService] {assetName} is missing from ReplicatedStorage.Assets`)
			end
			continue
		end
		local model = (asset :: Model):Clone() :: Model
		model.Name = entry.id
		model:SetAttribute("Built", built)
		model:PivotTo(SpaLayout.slotSpot(entry.spot, slot))
		anchorAll(model)
		if not built then
			local item = BuildRules.item(entry.id, isOn) :: BuildRules.Item
			label(model, item.name, `{item.price} coins`)
		end
		model.Parent = folder
	end
	-- the kitten builds stations; under tubBuilds it is the one builder, so it builds whatever is running
	local running = BuildRules.cleanBuilds(save.builds)
	if BuildRules.allNow(LiveFlags.isOn) then
		table.clear(running) -- (buildInstant, issue 4733) BuildService finishes these in a moment: no building look
	end
	local kittenBuild = running[BuildRules.ITEMS.BrushTable.slot]
	if kittenBuild == nil and isOn(BuildRules.TUBS_FLAG) then
		kittenBuild = running.room
	end
	-- (anyTwoBuilds) the Second Builder's build is a build too
	kittenBuild = kittenBuild or running[BuildRules.EXTRA]
	-- (builderAway) refresh passes whether the builder stands, with his stay after a build; others draw him only
	-- while something builds
	local shown = if builderShown ~= nil
		then builderShown
		else not isOn(BuilderAwayRules.FLAG) or kittenBuild ~= nil
	drawKitten(folder, assets :: Instance, slot, kittenBuild, shown)
	-- noVipRoom (issue 1063): no VIP Room at all. Its old doorway is wall in the plot models themselves (issue 3962,
	-- plot.py BACK_DOORS), so nothing is drawn there. The door below is the old VIP Room's: with noVipRoom off it
	-- would stand against that wall until the plots are built again with the doorway back in BACK_DOORS.
	if BuildRules.shown(SpaLayout.VIP_ID, isOn) then
		-- The VIP Room door: locked, a building site while it builds, gone once built.
		local vip = BuildRules.item(SpaLayout.VIP_ID, isOn) :: BuildRules.Item
		local vipBuild = BuildRules.buildOf(running, SpaLayout.VIP_ID)
		local building = vipBuild ~= nil
		if not save.stations[SpaLayout.VIP_ID] then
			local doorName = if building
				then SpaLayout.VIP_BUILDING_ASSET
				else SpaLayout.VIP_LOCKED_ASSET
			local door = (assets :: Instance):FindFirstChild(doorName)
			if door and door:IsA("Model") then
				local model = (door :: Model):Clone() :: Model
				model.Name = SpaLayout.VIP_ID
				model:SetAttribute("Built", false)
				if building and vipBuild then
					model:SetAttribute("EndsAt", vipBuild.endsAt)
				end
				model:PivotTo(SpaLayout.slotSpot(SpaLayout.VIP_SPOT, slot))
				anchorAll(model)
				if building and vipBuild then
					buildingLabel(model, vip.name, vipBuild.endsAt)
				else
					label(model, vip.name, `{vip.price} coins`)
				end
				model.Parent = folder
			elseif not warned[doorName] then
				warned[doorName] = true
				warn(`[StationService] {doorName} is missing from ReplicatedStorage.Assets`)
			end
		elseif isOn(BuildRules.TUBS_FLAG) then
			drawVipRoom(folder, assets :: Instance, slot, save.index)
		end
	end
	local gardenBuilt = save.stations[GardenRules.ID] == true
	local unlocked = ExpansionRules.isUnlocked(save.expansionUnlocked == true, gardenBuilt)
	local hotel = isOn(ExpansionRules.FLAG) and isOn(HotelRules.FLAG)
	if hotel then
		drawHotel(folder, assets :: Instance, slot, save, running, isOn)
	elseif isOn(ExpansionRules.FLAG) then
		drawBackDoor(folder, assets :: Instance, slot, unlocked)
	end
	if BuildRules.shown(GardenRules.ID, isOn) then
		if hotel then
			-- (catHotel) the hotel holds the back door: the Garden stands in the side yard, the VIP Room's old site,
			-- only with noVipRoom on (Review-QA on #1103) and once the plot has that spot
			-- (hotelWing) the wing covers the side yard, so no side Garden is drawn where it stands
			local wing = (assets :: Instance):FindFirstChild(HotelRules.WING_AREA_ASSET)
			local wingStands = HotelRules.wingHere(isOn) and wing ~= nil and wing:IsA("Model")
			-- (hotelPlay, issue 2544) the playroom covers it too
			local play = (assets :: Instance):FindFirstChild(HotelRules.PLAY_AREA_ASSET)
			if HotelRules.playHere(isOn) and play ~= nil and play:IsA("Model") then
				wingStands = true
			end
			if
				HotelRules.gardenAtSide(isOn)
				and SpaLayout.PLOT_SPOTS[HotelRules.GARDEN_SPOT] ~= nil
				and not wingStands
			then
				drawGarden(
					folder,
					assets :: Instance,
					slot,
					save,
					running,
					isOn,
					HotelRules.GARDEN_SPOT
				)
			end
		elseif ExpansionRules.showGarden(isOn, unlocked, gardenBuilt) then
			drawGarden(folder, assets :: Instance, slot, save, running, isOn, GardenRules.SPOT)
		end
	end
	folder.Parent = plot
end

-- Draws the player's stations and pads in their plot.
function StationService.refresh(player: Player)
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if slot == nil or plot == nil then
		return
	end
	clear(plot)
	local save = DataService.get(player)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if not LiveFlags.isOn(FLAG) or save == nil or assets == nil then
		return
	end
	-- (builderAway) the builder stands only while a build or upgrade runs or waits for its tap, and a few seconds
	-- after the last one; then this draws the plot again without him
	local busy = BuilderAwayRules.busy(save.builds, LiveFlags.isOn(BuildRules.TUBS_FLAG))
	local shown, state = BuilderAwayRules.step(
		LiveFlags.isOn(BuilderAwayRules.FLAG),
		busy,
		builderStates[slot],
		os.clock()
	)
	local stayStarted = state.stayUntil > 0
		and (builderStates[slot] == nil or builderStates[slot].stayUntil ~= state.stayUntil)
	builderStates[slot] = state
	if stayStarted then
		local stayUntil = state.stayUntil
		task.delay(BuilderAwayRules.STAY + 0.1, function()
			local now = builderStates[slot]
			if
				player.Parent ~= nil
				and SpaLayout.slotOf(player) == slot
				and now
				and now.stayUntil == stayUntil
			then
				StationService.refresh(player)
			end
		end)
	end
	drawInto(plot, slot, assets :: Instance, save, LiveFlags.isOn, shown)
	-- (catHotel) the Player attribute the back door's prompt reads: true while the Cat Hotel's build runs
	local running = BuildRules.cleanBuilds(save.builds)
	local hotelBuild, hotelSlot = BuildRules.buildOf(running, HotelRules.ID)
	player:SetAttribute(
		HotelRules.BUILDING_ATTRIBUTE,
		LiveFlags.isOn(HotelRules.FLAG) and hotelBuild ~= nil
	)
	-- (anyTwoBuilds) the slot its build runs in, for the back door's Finish now: not always the hotel's own
	player:SetAttribute(HotelRules.BUILD_SLOT_ATTRIBUTE, hotelSlot)
	local folder = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	if folder and folder:IsA("Folder") then
		for _, hook in drawnHooks do
			task.spawn(hook, player, folder :: Folder)
		end
	end
end

-- Calls `hook(player, folder)` each time the player's plot is drawn again, with its new stations folder (HotelService
-- puts the hotel's guests in it).
function StationService.onDrawn(hook: (player: Player, folder: Folder) -> ())
	table.insert(drawnHooks, hook)
end

-- Draws the pets in the player's finished garden again (PetService, after every change to the pets), leaving the
-- rest of the plot as it is.
function StationService.refreshGarden(player: Player)
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
	local garden = if folder then folder:FindFirstChild(GardenRules.AREA_NAME) else nil
	local save = DataService.get(player)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if garden == nil or not garden:IsA("Model") or save == nil or assets == nil then
		return
	end
	drawGardenPets(
		garden :: Model,
		assets :: Instance,
		if LiveFlags.isOn(CrateRules.FLAG) then save.pets else nil,
		petsAway(save)
	)
end

-- Draws plot `slot` as if its owner had these stations and builds, whatever the switches say, replacing what is
-- there. Only for StreetLoadService's frame check on a full street.
function StationService.drawSlot(
	slot: number,
	stations: { [string]: boolean },
	builds: { [string]: any }
)
	local plot = SpaLayout.plotModel(slot)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if plot == nil or assets == nil then
		return
	end
	clear(plot)
	drawInto(plot, slot, assets :: Instance, { stations = stations, builds = builds }, function()
		return true
	end)
end

function StationService.clearSlot(slot: number)
	local plot = SpaLayout.plotModel(slot)
	if plot then
		clear(plot)
	end
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		StationService.refresh(player)
	end
end

function StationService.Init(_services: { [string]: any }) end

function StationService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		StationService.refresh(player)
	end)
	Players.PlayerAdded:Connect(function(player: Player)
		player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(function()
			StationService.refresh(player)
		end)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local slot = SpaLayout.slotOf(player)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		if plot then
			clear(plot)
		end
		if slot then
			builderStates[slot] = nil -- (builderAway) the next owner starts fresh
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(refreshAll)
	-- (builderAway, issue 2493) the idle builder goes or comes back
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BuilderAwayRules.FLAG)
		:Connect(refreshAll)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(refreshAll)
	-- (buildInstant, issue 4733) the builder and the back door's building site go or come back
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. BuildRules.ALL_NOW_FLAG)
		:Connect(refreshAll)
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.BUILDER_FLAG)
		:Connect(refreshAll)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. NO_PADS_FLAG)
		:Connect(refreshAll)
	-- spaTidy (issue 1756): the extra tubs go or come back
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SpaLayout.TIDY_FLAG)
		:Connect(refreshAll)
	-- hotelBig (issue 1860): the bigger hotel stands, or the first one comes back
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HotelRules.BIG_FLAG)
		:Connect(refreshAll)
	-- hotelPlay (issue 2544): the playroom stands, or the hotel before it comes back
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. HotelRules.PLAY_FLAG)
		:Connect(refreshAll)
	-- a station's own switches (#267, tubBuilds) show or hide it and its pad
	for _, flag in BuildRules.itemFlags() do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	refreshAll()
	-- the room build signs count down; a finished build redraws the plot (BuildService), which drops its sign
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			for text, entry in countdowns do
				if text.Parent == nil then
					countdowns[text] = nil
				else
					local line = `{entry.title}\n{BuildRules.leftText(entry.endsAt - now)}`
					if text.Text ~= line then
						text.Text = line
					end
				end
			end
		end
	end)
end

return StationService
