--!strict
-- FigureService: the customers waiting at a player's door, drawn by the server in that player's own plot so the
-- whole street sees them. Each customer is a Roblox R15 figure (Players:CreateHumanoidModelFromDescription, which
-- only the server may call) in one of the style guide's four looks (section 15: body colours and one accessory),
-- holding Model-Agent's carrier by its Grip with the customer's dirty cat inside at the carrier's CatScale.
-- SpaService calls showQueue whenever it sends the queue. The figures only show the queue; they change nothing.
-- Behind the LiveFlags switch `customerFigures` (and `customers`), off by default. While it is off, or before the
-- plot is placed, each client draws its own placeholder line (DoorController).
--
-- With the switch `townsfolk` on (#446), each customer is instead one of Model-Agent's eight townsfolk
-- (CleanACat_NPC_Customer_<Name>, a plain anchored Model with jointed limbs, keeping its asset name so Motion-FX's
-- CustomerMotion finds it), the carrier on the Grip in its right hand. A customer who was not in the line as last
-- drawn is placed on the pavement and one who moved up is placed on their old mat, each marked with their mat and the
-- time they set off (WalkRules); every client walks them there (CustomerWalkController).
--
-- With the switch `localCustomers` on as well (issue 1579), no customer model is built here at all. Each customer is a
-- record (LineRecord: a Configuration with the same attributes a figure carries, its cat on the counter a child
-- Configuration) in the plot's CustomerLine folder, and each device builds the figure from it, whole
-- (Controllers/CustomerLineController). A server-built figure reached a device piece by piece while that device was
-- already walking it, which left legs, arms and carriers behind (Derek's screenshot of 2026-12-03). Everything below
-- that only reads or sets attributes works on a record as it does on a figure; what touched parts has a record branch.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarryRules = require(Shared:WaitForChild("CarryRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local HeartRules = require(Shared:WaitForChild("HeartRules"))
local IdleRules = require(Shared:WaitForChild("IdleRules"))
local LineRecord = require(Shared:WaitForChild("LineRecord"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaRules = require(Shared:WaitForChild("SpaRules"))
local SpecialRules = require(Shared:WaitForChild("SpecialRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))
local WalkRules = require(Shared:WaitForChild("WalkRules"))

local LineLooks = require(script.Parent.Parent.Util.LineLooks)

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local FLAG = "customerFigures"
local TOWNSFOLK_FLAG = "townsfolk"
local SWAP_FLAG = "lineSwap" -- issue 571
local REUSE_FLAG = "lineReuse" -- issues 571 and 570: the line is redrawn in place, each customer kept
local LOOK_ATTRIBUTE = "LineLook" -- the customer's look number on their townsfolk figure, so a redraw finds them
local LEAVING_ATTRIBUTE = "LineLeaving" -- a leaver's figure waiting for the redraw to take it away
local STEP_UP_DELAY = 1.2 -- seconds a customer waits before stepping up into a leaver's place (issue 570; 0.8 s still
-- overlapped the leaver's fading copy by half a stud in bug hunt B4)
-- Seconds a leaver's figure stays (server side) after the redraw that took them out of the line, so the device that
-- hears CustomerLeft after that redraw still finds it for the walk off copy; that device hides it at once.
local LEAVE_LINGER = 0.5
-- Model-Agent's townsfolk (#446), CleanACat_NPC_Customer_<name>. A look number n is TOWNSFOLK[n % #TOWNSFOLK + 1].
local TOWNSFOLK = { "Sunny", "Mo", "Pip", "Rae", "Juno", "Bea", "Theo", "Kit" }
local CUSTOMERS_FLAG = "customers"
local FOLDER_NAME = "Customers"
-- Each drawn customer's place in the line as shown, 1 at the front, for SetHearts and the client's CustomerLeft.
local PLACE_ATTRIBUTE = "LinePlace"
local CARRIER_ASSET = "CleanACat_Prop_Carrier"
-- Model-Agent's carrier looks (#458), the same Attachments and attributes as the first: each customer keeps one by
-- their look number, so a line is not three of one thing. A look not in the game yet falls back to the first.
local CARRIER_LOOKS = { CARRIER_ASSET, "CleanACat_Prop_CarrierSky", "CleanACat_Prop_CarrierButter" }
local MAX_SHOWN = 3 -- one on each queue mat

-- (switch catIdles) Whether waiting cats get the Idle mark (IdleRules, issue 1139).
local function idlesOn(): boolean
	return LiveFlags.isOn(IdleRules.FLAG)
end

-- How many customers are drawn: one on each mat, or with benchGrow every bench place (SpotBench4 to 6).
local function maxShown(): number
	return if SpaRules.benchOn(LiveFlags.isOn) then SpaRules.MAX_QUEUE else MAX_SHOWN
end

local FigureService = {}

-- (switch localCustomers, issue 1579) Customers are records the devices build from, not models built here.
local function localOn(): boolean
	return LiveFlags.isOn(LineRecord.FLAG) and LiveFlags.isOn(TOWNSFOLK_FLAG)
end

-- The plot's folder the line is kept in: records with localCustomers, figures without.
local function folderName(): string
	return if localOn() then LineRecord.FOLDER else FOLDER_NAME
end

local function isRecord(figure: Instance): boolean
	return figure:IsA("Configuration")
end

-- Where a customer was put: a figure's pivot, a record's LineSpot.
local function pivotOf(figure: Instance): CFrame
	if figure:IsA("Model") then
		return (figure :: Model):GetPivot()
	end
	return LineRecord.frame(figure:GetAttribute(LineRecord.SPOT)) or CFrame.identity
end

-- (switch counterLine, issue 746) Waiting customers stand at the counter window with their cat on the counter in front
-- of them, their carrier empty in their hand.
-- Only on the big plot: the small plot has no counter, so its "counter" spots fall back to just in front of each
-- customer on the mats, and with the carrier hidden the cats floated beside them (Derek on dev, 2026-11-26, #871).
local function counterOn(): boolean
	return LiveFlags.isOn(CounterRules.FLAG) and LiveFlags.isOn(CarryRules.FLAG) and SpaLayout.big()
end

-- (switch counterCrate) A new customer brings their cat to the counter in its crate (CounterRules).
local function crateOn(): boolean
	return counterOn() and LiveFlags.isOn(CounterRules.CRATE_FLAG)
end

type Look = {
	name: string,
	skin: Color3,
	torso: Color3,
	legs: Color3,
	accessory: string,
}

-- Style guide section 15.
local LOOKS: { Look } = {
	{
		name = "Sunny",
		skin = Color3.fromHex("F3C9A2"),
		torso = Color3.fromHex("A8E6CF"),
		legs = Color3.fromHex("2F3E5C"),
		accessory = "CleanACat_NPC_SunHat",
	},
	{
		name = "Mo",
		skin = Color3.fromHex("7A4B32"),
		torso = Color3.fromHex("F6DFA0"),
		legs = Color3.fromHex("3C7DD9"),
		accessory = "CleanACat_NPC_Scarf",
	},
	{
		name = "Pip",
		skin = Color3.fromHex("C98E6A"),
		torso = Color3.fromHex("8FD3FE"),
		legs = Color3.fromHex("E3C49C"),
		accessory = "CleanACat_NPC_ToteBag",
	},
	{
		name = "Rae",
		skin = Color3.fromHex("C98E6A"),
		torso = Color3.fromHex("FFB3C7"),
		legs = Color3.fromHex("2F3E5C"),
		accessory = "CleanACat_NPC_SunHat",
	},
}

local templates: { [string]: Model } = {}
local building: { [string]: boolean } = {}
-- Each player's door line as last drawn, with every customer's look, so a look moves up the line with its owner and
-- goes to the front with them when picked (#206). A look number n is LOOKS[n % #LOOKS + 1].
local lines: { [Player]: LineLooks.Line } = {}
-- (switch catBack) the customer each player served last and their look, until the next serve or a put back
local lastServed: { [Player]: { kind: string, look: number } } = {}
-- (switch backStands, issue 2000; Sync-Agent's Studio check, 2026-12-07: "after every put back, the owner is sent out
-- to the street and walks back in with a crate, just like a new customer") the look that came back with a put back,
-- until the next redraw: that customer is drawn at their place at once
local BACK_STANDS_FLAG = "backStands"
local returned: { [Player]: number } = {}
-- The look numbers of the townsfolk last put in each player's plot, front first, so the next draw knows who moved.
local shown: { [Player]: { number } } = {}
-- Each player's newest in-place redraw (lineReuse): a redraw whose figure loading yielded stops if a newer one began,
-- so two quick redraws never both walk in the same newcomer (Review-QA's note on #596).
local redraws: { [Player]: number } = {}
-- Leavers' figures that wait LEAVE_LINGER before going (a customer who left; not one a worker took). A strong table
-- (a weak one on Instances can lose an entry while the figure still exists); an entry goes when its figure does.
local lingering: { [Instance]: boolean } = {}
local warned: { [string]: boolean } = {}

local function warnOnce(key: string, text: string)
	if not warned[key] then
		warned[key] = true
		warn(`[FigureService] {text}`)
	end
end

local function asset(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	if found == nil and assets then
		-- (switch catStash, issue 1329) a stashed model comes back into Assets before it is drawn
		AssetStashService.need(name)
		found = assets:FindFirstChild(name)
	end
	if found and found:IsA("Model") then
		return found :: Model
	end
	warnOnce(name, `{name} is missing from ReplicatedStorage.Assets`)
	return nil
end

local function setAll(model: Instance, anchored: boolean)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local part = descendant :: BasePart
			part.Anchored = anchored
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
end

-- Model-Agent's accessory model as a Roblox Accessory: its parts welded to Handle.
local function accessoryFrom(model: Model): Accessory?
	local handle = model:FindFirstChild("Handle")
	if handle == nil or not handle:IsA("BasePart") then
		return nil
	end
	local accessory = Instance.new("Accessory")
	accessory.Name = model.Name
	local copy = model:Clone()
	for _, part in copy:GetChildren() do
		part.Parent = accessory
	end
	copy:Destroy()
	local newHandle = accessory:FindFirstChild("Handle") :: BasePart
	for _, part in accessory:GetDescendants() do
		if part:IsA("BasePart") and (part :: Instance) ~= (newHandle :: Instance) then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = newHandle
			weld.Part1 = part :: BasePart
			weld.Parent = newHandle
		end
	end
	setAll(accessory, false)
	return accessory
end

-- One figure per look, made once (the call yields), then cloned for every customer.
local function template(look: Look): Model?
	while building[look.name] do
		task.wait() -- another draw is making this look; use its result
	end
	local made = templates[look.name]
	if made then
		return made
	end
	building[look.name] = true
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = look.skin
	description.LeftArmColor = look.skin
	description.RightArmColor = look.skin
	description.TorsoColor = look.torso
	description.LeftLegColor = look.legs
	description.RightLegColor = look.legs
	local ok, result = pcall(function()
		return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R15)
	end)
	building[look.name] = nil
	if not ok then
		warnOnce("rig", `could not make a customer figure: {result}`)
		return nil
	end
	local figure = result :: Model
	figure.Name = `Customer_{look.name}`
	local humanoid = figure:FindFirstChildOfClass("Humanoid")
	if humanoid then
		(humanoid :: Humanoid).DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local hat = asset(look.accessory)
		local accessory = if hat then accessoryFrom(hat) else nil
		if accessory then
			(humanoid :: Humanoid):AddAccessory(accessory)
		end
	end
	setAll(figure, false)
	templates[look.name] = figure
	return figure
end

-- Which carrier the customer of `lookNumber` with a cat of `kind` holds. `looks` is how many figure looks there are.
local function carrierAssetFor(kind: string, lookNumber: number, looks: number): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	-- stepped past the figure looks, so one figure look does not always carry the same carrier
	local wanted = if CatRules.isSpecial(kind)
		then SpecialRules.CARRIER -- a special visitor's royal carrier (Model-Agent #476)
		else CARRIER_LOOKS[(lookNumber + lookNumber // looks) % #CARRIER_LOOKS + 1]
	local variant = if assets then assets:FindFirstChild(wanted) else nil
	return if variant and variant:IsA("Model") then variant :: Model else asset(CARRIER_ASSET)
end

-- The carrier hanging from `hand` (the figure's right hand) by its Grip, door to the front, the cat inside. `looks`
-- is how many figure looks there are.
local function carrierFor(
	figure: Model,
	hand: Instance?,
	kind: string,
	lookNumber: number,
	looks: number,
	empty: boolean?
): Model?
	local carrierAsset = carrierAssetFor(kind, lookNumber, looks)
	if carrierAsset == nil or hand == nil or not hand:IsA("Attachment") then
		return nil
	end
	local carrier = carrierAsset:Clone() :: Model
	carrier.Name = "Carrier"
	local grip = carrier:FindFirstChild("Grip", true)
	local seat = carrier:FindFirstChild("CatSeat", true)
	if grip == nil or not grip:IsA("Attachment") then
		carrier:Destroy()
		return nil
	end
	local pivot = carrier:GetPivot()
	local gripLocal = pivot:PointToObjectSpace((grip :: Attachment).WorldPosition)
	local facing = figure:GetPivot().Rotation
	carrier:PivotTo(
		CFrame.new((hand :: Attachment).WorldPosition) * facing * CFrame.new(-gripLocal)
	)
	setAll(carrier, true)
	local cat = if empty then nil else asset(`CleanACat_Cat_{kind}_Dirty`)
	if cat and seat and seat:IsA("Attachment") then
		local copy = cat:Clone() :: Model
		local scale = carrier:GetAttribute("CatScale")
		copy:ScaleTo(if type(scale) == "number" and scale > 0 then scale else 0.8)
		copy:PivotTo((seat :: Attachment).WorldCFrame)
		setAll(copy, true)
		IdleRules.mark(copy, "carrier", idlesOn())
		copy.Parent = carrier
	end
	return carrier
end

local function folderOf(player: Player): (Model?, Instance?)
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	return plot, if plot then plot:FindFirstChild(folderName()) else nil
end

-- Takes the line out of `plot`, as figures or as records (the switch may just have changed).
local function clearPlot(plot: Instance?)
	if plot == nil then
		return
	end
	for _, name in { FOLDER_NAME, LineRecord.FOLDER } do
		local old = plot:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

local function clear(player: Player)
	clearPlot((folderOf(player)))
end

-- The `index`th spot of the line of mats in plot `slot` (SpaLayout.lineSpot for a slot instead of a player); past
-- the last mat the line goes on down the pavement.
local function lineSpotOf(index: number, slot: number): CFrame
	local name, past, before = SpaLayout.lineName("SpotQueue", index, true)
	local cframe = SpaLayout.slotSpot(name, slot)
	if past <= 0 then
		return cframe
	end
	return cframe + (cframe.Position - SpaLayout.slotSpot(before, slot).Position) * past
end

-- (switch spaInside, issue 1890) The doorway a walk from `from` to `to` in plot `slot` goes through, or nil when
-- both ends are the same side of the walk-in room's front wall (and always without that room).
-- The second value is the way into the room there (the doorway spot's LookVector), with the doorway only.
local function doorVia(from: CFrame, to: CFrame, slot: number): (Vector3?, Vector3?)
	if not SpaLayout.inside() then
		return nil, nil
	end
	local door = SpaLayout.slotSpot(SpaLayout.DOOR_SPOT, slot)
	local via = WalkRules.doorVia(from.Position, to.Position, door.Position, door.LookVector)
	return via, if via then door.LookVector else nil
end

-- (townRing, issue 2127) Where a new customer for plot `slot` starts, and the path's end and the pavement their walk
-- goes through: on the ring, up the garden path nearest the spa's pavement (TownPropRules.entry); else, or when the
-- town has no paths, on the pavement itself. `near` (switch firstSooner) starts them on the pavement on the ring too.
local function walkInStart(slot: number, near: boolean): (CFrame, Vector3?, Vector3?)
	local kerb = lineSpotOf(WalkRules.STREET_PLACE, slot)
	if near or not SpaLayout.ring() then
		return kerb, nil, nil
	end
	local joins: { [number]: Vector3 } = {}
	local ins: { [number]: Vector3 } = {}
	for k = 1, TownPropRules.PATHS do
		local join = SpaLayout.townAttachment(TownPropRules.PATH_JOIN_PREFIX .. k)
		local outer = SpaLayout.townAttachment(TownPropRules.PATH_IN_PREFIX .. k)
		if join and outer then
			joins[k] = join.WorldPosition
			ins[k] = outer.WorldPosition
		end
	end
	local entry, join = TownPropRules.entry(kerb.Position, joins, ins)
	if entry == nil or join == nil then
		return kerb, nil, nil
	end
	local ahead = Vector3.new(join.X - entry.X, 0, join.Z - entry.Z)
	local start = if ahead.Magnitude > 1e-3
		then CFrame.lookAt(entry, entry + ahead)
		else CFrame.new(entry) * kerb.Rotation
	return start, join, kerb.Position
end

-- (switch firstSooner, issue 4576) Whether `player`'s new customers start on their pavement: a spa that has served
-- nobody yet.
local function startsNear(player: Player): boolean
	if not LiveFlags.isOn(WalkRules.NEAR_FLAG) then
		return false
	end
	local save = DataService.get(player)
	return WalkRules.startsNear(if save then save.stars else nil)
end

-- Sends a figure on a walk from where it stands (`from`) to `to`, setting off at `at`: through the doorway when the
-- walk-in room's front wall is between them, and (townRing) first down the path to `join` and along the ring to
-- `kerb` when given. The start time is set last, because a client starts the walk when it changes.
local function sendWalk(
	figure: Instance,
	from: CFrame,
	to: CFrame,
	at: number,
	slot: number,
	join: Vector3?,
	kerb: Vector3?
)
	figure:SetAttribute(WalkRules.TO_ATTRIBUTE, to)
	figure:SetAttribute(WalkRules.JOIN_ATTRIBUTE, join)
	figure:SetAttribute(WalkRules.KERB_ATTRIBUTE, kerb)
	local via, into = doorVia(from, to, slot)
	figure:SetAttribute(WalkRules.VIA_ATTRIBUTE, via)
	-- (doorWalk) square through the doorway
	figure:SetAttribute(
		WalkRules.INTO_ATTRIBUTE,
		if LiveFlags.isOn(WalkRules.DOOR_FLAG) then into else nil
	)
	figure:SetAttribute(WalkRules.AT_ATTRIBUTE, at)
end

-- The points of the walk `figure` was sent on from `from` to `mat` (WalkRules.route).
local function routeOf(figure: Instance, from: Vector3, mat: Vector3): { Vector3 }
	return WalkRules.route(
		from,
		WalkRules.point(figure:GetAttribute(WalkRules.JOIN_ATTRIBUTE)),
		WalkRules.point(figure:GetAttribute(WalkRules.KERB_ATTRIBUTE)),
		WalkRules.point(figure:GetAttribute(WalkRules.VIA_ATTRIBUTE)),
		mat,
		WalkRules.point(figure:GetAttribute(WalkRules.INTO_ATTRIBUTE))
	)
end

-- Where the customer at place `index` of plot `slot` stands: on the mats, or with benchGrow places 4 to 6 on
-- SpotBench<index> (SpaLayout.benchSpot for a slot).
local function queueSpot(index: number, slot: number): CFrame
	local counter = if counterOn()
		then SpaLayout.counterSpot(CounterRules.SPOT_PREFIX, index, slot)
		else nil
	if counter then
		return counter -- (switch counterLine) at the counter window
	end
	local bench = `SpotBench{index}`
	if SpaRules.benchOn(LiveFlags.isOn) and SpaLayout.plotSpot(bench) then
		return SpaLayout.slotSpot(bench, slot)
	end
	return lineSpotOf(index, slot)
end

-- (switch counterLine) Where the cat of the customer at place `index` of plot `slot` sits on the counter: the plot's
-- SpotCounterCat<index>, else CounterRules.CAT_UP and CAT_FORWARD from where they stand.
local function catSpot(index: number, slot: number): CFrame
	return SpaLayout.counterSpot(CounterRules.CAT_SPOT_PREFIX, index, slot)
		or queueSpot(index, slot)
			* CFrame.new(0, CounterRules.CAT_UP, -CounterRules.CAT_FORWARD)
end

-- (switch counterLine) The dirty cat of `kind` on the counter for the customer of `lookNumber` at `place`, pivoted at
-- `at`: anchored, never colliding, with its place and its customer's look for Design's card and the take prompt.
local function counterCat(kind: string, lookNumber: number, place: number, at: CFrame): Model?
	local base = asset(`CleanACat_Cat_{kind}_Dirty`)
	if base == nil then
		return nil
	end
	local cat = base:Clone() :: Model
	cat.Name = CounterRules.CAT_NAME
	cat:ScaleTo(CounterRules.CAT_SCALE)
	cat:PivotTo(at)
	setAll(cat, true)
	for _, part in cat:GetDescendants() do
		if part:IsA("BasePart") then
			(part :: BasePart).CanCollide = false
			(part :: BasePart).CanTouch = false
		end
	end
	cat:SetAttribute(CounterRules.PLACE_ATTRIBUTE, place)
	cat:SetAttribute(CounterRules.LOOK_ATTRIBUTE, lookNumber)
	cat:SetAttribute(CounterRules.KIND_ATTRIBUTE, kind)
	IdleRules.mark(cat, "table", idlesOn())
	return cat
end

-- (switch localCustomers) The same cat as a record under its customer's: what to build, where, and the attributes
-- the model carries. Nil when the game has no such cat.
local function counterCatRecord(
	kind: string,
	lookNumber: number,
	place: number,
	at: CFrame
): Configuration?
	local base = asset(`CleanACat_Cat_{kind}_Dirty`)
	if base == nil then
		return nil
	end
	local cat = Instance.new("Configuration")
	cat.Name = CounterRules.CAT_NAME
	cat:SetAttribute(LineRecord.CAT_ASSET, base.Name)
	cat:SetAttribute(LineRecord.CAT_PARTS, #base:GetDescendants())
	cat:SetAttribute(LineRecord.CAT_AT, at)
	cat:SetAttribute(CounterRules.PLACE_ATTRIBUTE, place)
	cat:SetAttribute(CounterRules.LOOK_ATTRIBUTE, lookNumber)
	cat:SetAttribute(CounterRules.KIND_ATTRIBUTE, kind)
	IdleRules.mark(cat, "table", idlesOn())
	return cat
end

-- (switch counterDirt, issue 1171) Each plot's dirt levels in the line as shown (SpaService's shownDirt), and whose.
local dirtBySlot: { [number]: { player: Player, dirts: { number } } } = {}

-- Trims a figure's cat on the counter and the one in its carrier to `level`, once each (DirtRules.trim, as the held
-- copy is), so the cat looks the same before and after a take.
local function trimCats(figure: Instance, level: number)
	if isRecord(figure) then
		-- once, as each cat model is: the device trims the cats it built
		if figure:GetAttribute(LineRecord.DIRT) == nil then
			figure:SetAttribute(LineRecord.DIRT, level)
		end
		return
	end
	local cats: { Instance } = {}
	local onCounter = figure:FindFirstChild(CounterRules.CAT_NAME)
	if onCounter then
		table.insert(cats, onCounter)
	end
	local carrier = figure:FindFirstChild("Carrier", true)
	if carrier then
		for _, child in carrier:GetChildren() do
			if child:IsA("Model") and CounterRules.isCarrierCat(child.Name) then
				table.insert(cats, child)
			end
		end
	end
	for _, cat in cats do
		if cat:IsA("Model") and cat:GetAttribute(DirtRules.ATTRIBUTE) == nil then
			DirtRules.trim(cat, level)
			cat:SetAttribute(DirtRules.ATTRIBUTE, level)
		end
	end
end

local function trimShown(figure: Instance, index: number, slot: number)
	local entry = dirtBySlot[slot]
	if entry == nil or not LiveFlags.isOn(CounterRules.DIRT_FLAG) then
		return
	end
	local level = DirtRules.levelOf(entry.dirts[index])
	if level then
		trimCats(figure, level)
	end
end

-- A figure's place in the line as shown, on it and on its cat on the counter.
local function setPlace(figure: Instance, index: number, slot: number)
	figure:SetAttribute(PLACE_ATTRIBUTE, index)
	local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
	if cat then
		cat:SetAttribute(CounterRules.PLACE_ATTRIBUTE, index)
		-- where it sits on the counter, which each device seats it at once the customer stands there (issue 923)
		cat:SetAttribute(CounterRules.SPOT_AT_ATTRIBUTE, catSpot(index, slot))
	end
	trimShown(figure, index, slot)
end

local SPARE_SLACK = 0.25 -- a timer that wakes this much early still counts as due

-- (switch carrierOneCat, issue 1475) Takes the carrier's own cat out of `figure`'s carrier: the cat on the counter is
-- the one players see from the set-down on (CounterRules.ONE_CAT_FLAG).
local function dropSpare(figure: Instance)
	if isRecord(figure) then
		if figure:GetAttribute(LineRecord.SPARE_GONE) ~= true then
			figure:SetAttribute(LineRecord.SPARE_GONE, true) -- the device takes it out of the carrier it built
		end
		return
	end
	local carrier = figure:FindFirstChild("Carrier", true)
	if carrier == nil then
		return
	end
	for _, child in carrier:GetChildren() do
		if child:IsA("Model") and CounterRules.isCarrierCat(child.Name) then
			child:Destroy()
		end
	end
end

-- A leaving customer picks their cat up off the counter: it goes back in their carrier, so it walks off with them.
local function packCat(figure: Instance)
	local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
	if cat and isRecord(figure) then
		if LiveFlags.isOn(CounterRules.ONE_CAT_FLAG) then
			dropSpare(figure)
		end
		cat:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
		IdleRules.mark(cat, nil, false)
		cat.Name = CounterRules.PACKED_NAME -- no take, no hand-over and no settle check finds it from here
		cat:SetAttribute(LineRecord.CAT_PACKED, true) -- set last: the device packs its cat when it sees this
		return
	end
	if cat == nil or not cat:IsA("Model") then
		return
	end
	local carrier = figure:FindFirstChild("Carrier", true)
	local seat = if carrier then carrier:FindFirstChild("CatSeat", true) else nil
	if carrier == nil or seat == nil or not seat:IsA("Attachment") then
		cat:Destroy()
		return
	end
	if LiveFlags.isOn(CounterRules.ONE_CAT_FLAG) then
		dropSpare(figure) -- a customer leaving mid set-down: one cat in the carrier, not two
	end
	local scale = carrier:GetAttribute("CatScale")
	local model = cat :: Model
	model:ScaleTo(if type(scale) == "number" and scale > 0 then scale else 0.8)
	model:PivotTo((seat :: Attachment).WorldCFrame)
	model:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
	IdleRules.mark(model, nil, false) -- leaving with its customer: busy
	model.Name = CounterRules.PACKED_NAME
	model.Parent = carrier
end

-- Look numbers first, first + 1, ... for `count` customers.
local function lookRun(first: number, count: number): { number }
	local run = {}
	for index = 1, count do
		run[index] = first + index - 1
	end
	return run
end

-- (switch localCustomers) The customer townsfolkFor would build, as a record: which models to clone, where the
-- customer is put, and the attributes a figure carries. Looking each model up here also brings a stashed one back
-- into Assets before the record reaches any device (AssetStashService), and its piece count lets a device see that
-- the model has fully arrived before it clones it.
local function recordFor(
	base: Model,
	lookNumber: number,
	kind: string,
	spot: CFrame,
	place: number?,
	slot: number?
): Configuration
	local record = Instance.new("Configuration")
	record.Name = base.Name
	record:SetAttribute(LineRecord.ASSET, base.Name)
	record:SetAttribute(LineRecord.PARTS, #base:GetDescendants())
	record:SetAttribute(LineRecord.SPOT, spot)
	local onCounter = counterOn() and place ~= nil and slot ~= nil
	local grip = base:FindFirstChild("Grip", true)
	local carrier = carrierAssetFor(kind, lookNumber, #TOWNSFOLK)
	local carrierGrip = if carrier then carrier:FindFirstChild("Grip", true) else nil
	if
		carrier
		and grip
		and grip:IsA("Attachment")
		and carrierGrip
		and carrierGrip:IsA("Attachment")
	then
		record:SetAttribute(LineRecord.CARRIER, carrier.Name)
		record:SetAttribute(LineRecord.CARRIER_PARTS, #carrier:GetDescendants())
		-- (switch counterCrate) the cat rides in the carrier up to the counter; without it the carrier is empty there
		local empty = onCounter and not crateOn()
		local seat = carrier:FindFirstChild("CatSeat", true)
		local cat = if empty then nil else asset(`CleanACat_Cat_{kind}_Dirty`)
		if cat and seat and seat:IsA("Attachment") then
			record:SetAttribute(LineRecord.CARRIER_CAT, cat.Name)
			record:SetAttribute(LineRecord.CARRIER_CAT_PARTS, #cat:GetDescendants())
		end
	end
	if onCounter then
		-- as townsfolkFor: from where the customer is put as it will be from their place
		local mat = queueSpot(place :: number, slot :: number)
		local relative = mat:ToObjectSpace(catSpot(place :: number, slot :: number))
		local cat = counterCatRecord(kind, lookNumber, place :: number, spot * relative)
		if cat then
			cat.Parent = record
			record:SetAttribute(LineRecord.HAS_CAT, true) -- a device builds once this cat's record is there too
		end
	end
	record:SetAttribute("CatKind", kind)
	if CatRules.isSpecial(kind) then
		record:SetAttribute(SpecialRules.FIGURE_ATTRIBUTE, true)
	end
	CollectionService:AddTag(record, LineRecord.TAG)
	return record
end

-- One of Model-Agent's townsfolk for look number `lookNumber`, holding the carrier with a cat of `kind`, standing on
-- `spot` (its pivot is on the floor between its feet, front -Z, as a spot's). With localCustomers, its record.
local function townsfolkFor(
	lookNumber: number,
	kind: string,
	spot: CFrame,
	place: number?,
	slot: number?
): Instance?
	local special = CatRules.isSpecial(kind)
	-- a special visitor is one of Model-Agent's three special customers (#476), each always with the same cat
	local look = if special
		then SpecialRules.lookFor(kind)
		else TOWNSFOLK[lookNumber % #TOWNSFOLK + 1]
	local base = asset(`CleanACat_NPC_Customer_{look}`)
	if localOn() then
		-- (switch flatCustomers, step two) the record names Model-Agent's flat model of the same look, which each
		-- device draws with Motion-FX's CustomerFigure; a look with no flat model keeps the jointed one
		local flat = if LiveFlags.isOn(LineRecord.FLAT_FLAG)
			then asset(
				`CleanACat_NPC_Townsfolk_{TownPropRules.winterLook(
					look,
					not special and Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE) == true
				)}`
			)
			else nil
		local named = flat or base
		return if named then recordFor(named, lookNumber, kind, spot, place, slot) else nil
	end
	if base == nil then
		return nil
	end
	local figure = base:Clone() :: Model
	figure:PivotTo(spot)
	setAll(figure, true)
	local grip = figure:FindFirstChild("Grip", true)
	-- Model-Agent's rebuilt customers (ArmsStraight, #874) hang both arms straight: the carrying arm turns out by the
	-- figure's CarryArmDegrees about the shoulder before the carrier is hung, so its Grip lands clear of the leg and
	-- the carrier hangs right on every client; CarryArmOut tells Motion-FX's CustomerMotion how far to turn it back
	-- in while the carrier is hidden (#871). Today's prebuilt arms are already turned out, so they are left alone.
	local arm = if grip then grip:FindFirstAncestorWhichIsA("Model") else nil
	local degrees = figure:GetAttribute("CarryArmDegrees")
	if
		arm
		and arm ~= (figure :: Instance)
		and figure:GetAttribute("ArmsStraight") == true
		and type(degrees) == "number"
		and degrees ~= 0
	then
		local armModel = arm :: Model
		armModel:PivotTo(armModel:GetPivot() * CFrame.Angles(0, 0, math.rad(degrees)))
		figure:SetAttribute("CarryArmOut", degrees)
	end
	local onCounter = counterOn() and place ~= nil and slot ~= nil
	-- (switch counterCrate) the cat rides in the carrier up to the counter; Motion-FX hides one of the two
	local carrier =
		carrierFor(figure, grip, kind, lookNumber, #TOWNSFOLK, onCounter and not crateOn())
	if carrier then
		-- under the arm's joint Model, so the carrier sways with the arm Motion-FX turns
		carrier.Parent = if arm and arm ~= (figure :: Instance) then arm else figure
	end
	if onCounter then
		-- the cat on the counter, placed from where the figure stands now as it will be from their place, so it lands
		-- on the counter as the figure arrives there (CustomerWalkController moves the whole figure)
		local mat = queueSpot(place :: number, slot :: number)
		local relative = mat:ToObjectSpace(catSpot(place :: number, slot :: number))
		local cat = counterCat(kind, lookNumber, place :: number, spot * relative)
		if cat then
			cat.Parent = figure
		end
	end
	figure:SetAttribute("CatKind", kind)
	if special then
		figure:SetAttribute(SpecialRules.FIGURE_ATTRIBUTE, true)
	end
	CollectionService:AddTag(figure, WalkRules.TAG)
	return figure
end

-- (switch counterCrate) Where the carrier of the customer at `place` is set down: the plot's SpotCounterCrate<place>,
-- else halfway from the customer to their cat at the counter top.
local function crateSpot(place: number, slot: number): CFrame
	local sits = catSpot(place, slot)
	local stands = queueSpot(place, slot)
	local halfway = stands.Position:Lerp(sits.Position, 0.5)
	return SpaLayout.counterSpot(CounterRules.CRATE_SPOT_PREFIX, place, slot)
		or CFrame.new(halfway.X, sits.Y, halfway.Z) * sits.Rotation
end

-- (switch counterCrate) Times the crate of `figure`'s cat on the counter (CounterRules.settleTimes): it goes down when
-- the figure, setting off from where it stands now at `walkAt`, reaches `mat` (the walk CustomerWalkController plays);
-- with no `walkAt` the cat already sits there.
-- Where each customer's current walk starts, once a step-up has given it a walk from part way (the drawn pivot stays
-- where the figure was first put; CustomerWalkController starts each new walk from where the figure stands).
-- A strong table, cleared when the figure is destroyed (Instance keys in weak tables are not reliably kept, #679).
local walkFrom: { [Instance]: Vector3 } = {}

-- Where `figure` stands at server time `now`, along the walk its WalkTo and WalkAt describe.
local function standsAt(figure: Instance, now: number): Vector3
	local from = walkFrom[figure] or pivotOf(figure).Position
	local to = figure:GetAttribute(WalkRules.TO_ATTRIBUTE)
	local at = figure:GetAttribute(WalkRules.AT_ATTRIBUTE)
	if typeof(to) ~= "CFrame" or type(at) ~= "number" then
		return from
	end
	local mat = to :: CFrame
	local speed = figure:GetAttribute("WalkSpeed")
	local points = routeOf(figure, from, mat.Position)
	local duration = WalkRules.duration(
		WalkRules.routeDistance(points),
		if type(speed) == "number" then speed else nil
	)
	local progress = WalkRules.progress(now - at, duration) or 0
	return WalkRules.routeAt(points, progress)
end

local function settleCat(
	figure: Instance,
	mat: CFrame,
	walkAt: number?,
	slot: number,
	start: Vector3?
)
	local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
	local place = if cat then cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE) else nil
	if cat == nil or type(place) ~= "number" or not crateOn() then
		return
	end
	cat:SetAttribute(CounterRules.CRATE_SPOT_ATTRIBUTE, crateSpot(place, slot))
	local arriveAt: number? = nil
	if walkAt then
		local from = start or pivotOf(figure).Position
		local speed = figure:GetAttribute("WalkSpeed")
		-- a walk just sent (no `start`) goes its whole route; a step up's new walk is not sent yet: straight
		local distance = if start
			then Vector3.new(mat.X - from.X, 0, mat.Z - from.Z).Magnitude
			else WalkRules.routeDistance(routeOf(figure, from, mat.Position))
		arriveAt = walkAt
			+ WalkRules.duration(distance, if type(speed) == "number" then speed else nil)
	end
	local now = Workspace:GetServerTimeNow()
	local setAt, readyAt = CounterRules.settleTimes(arriveAt, now)
	cat:SetAttribute(CounterRules.SET_ATTRIBUTE, setAt)
	cat:SetAttribute(CounterRules.READY_ATTRIBUTE, readyAt)
	if not LiveFlags.isOn(CounterRules.ONE_CAT_FLAG) then
		return
	end
	-- (switch carrierOneCat, issue 1475) the cat in the carrier goes once no device still needs it for the set-down
	local newcomer = figure:GetAttribute(WalkRules.FILE_ATTRIBUTE) == true
	local wait = CounterRules.spareWait(setAt, readyAt, now, newcomer)
	if wait <= 0 then
		dropSpare(figure) -- drawn at their place: no set-down plays, so it never reaches a device
		return
	end
	task.delay(wait, function()
		local set = cat:GetAttribute(CounterRules.SET_ATTRIBUTE)
		local ready = cat:GetAttribute(CounterRules.READY_ATTRIBUTE)
		if cat.Parent ~= figure or type(set) ~= "number" or type(ready) ~= "number" then
			return -- packed for a leave or gone with its figure: packCat and Destroy see to it
		end
		-- a step-up that moved the set-down later ran this again and has its own, later timer
		local file = figure:GetAttribute(WalkRules.FILE_ATTRIBUTE) == true
		local left = CounterRules.spareWait(set, ready, Workspace:GetServerTimeNow(), file)
		if left <= SPARE_SLACK then
			dropSpare(figure)
		end
	end)
end

-- The townsfolk for `kinds` in plot `slot`, front first. `from[index]` is where that customer stood as last drawn
-- (LineLooks.cameFrom: 0 for a new one); nil `from` puts everyone straight on their mat. `near`: walkInStart's.
-- Not parented yet.
local function buildTownsfolk(
	slot: number,
	kinds: { string },
	lookNumbers: { number },
	from: { number }?,
	near: boolean?
): Folder
	local folder = Instance.new("Folder")
	folder.Name = folderName()
	local now = Workspace:GetServerTimeNow()
	local arrivals = 0
	for index = 1, math.min(#kinds, maxShown()) do
		local mat = queueSpot(index, slot)
		local was = if from then from[index] else index
		local start = mat
		local newcomer = false
		local setOff = now
		local join: Vector3?, kerb: Vector3? = nil, nil
		if was == 0 then
			-- on the pavement, whatever the bench; (townRing) up the garden path
			start, join, kerb = walkInStart(slot, near == true)
			setOff = now + arrivals * WalkRules.FILE_GAP -- new customers come in single file
			arrivals += 1
			newcomer = true
		elseif was ~= nil and was ~= index then
			start = queueSpot(was, slot)
		end
		local figure = townsfolkFor(lookNumbers[index] or index, kinds[index], start, index, slot)
		if figure then
			setPlace(figure, index, slot)
			figure:SetAttribute(LOOK_ATTRIBUTE, lookNumbers[index] or index)
			if start ~= mat then
				sendWalk(figure, start, mat, setOff, slot, join, kerb)
				if newcomer then
					figure:SetAttribute(WalkRules.FILE_ATTRIBUTE, true)
				end
			end
			settleCat(figure, mat, if newcomer then setOff else nil, slot)
			figure.Parent = folder
		end
	end
	return folder
end

-- Builds the customers for `kinds` in plot `slot`, front first, customer `index` in look number `lookNumbers[index]`.
-- Not parented yet. May yield while a look's template is made. With `townsfolk` on, see buildTownsfolk.
local function buildFolder(
	slot: number,
	kinds: { string },
	lookNumbers: { number },
	from: { number }?,
	near: boolean?
): Folder
	if LiveFlags.isOn(TOWNSFOLK_FLAG) then
		return buildTownsfolk(slot, kinds, lookNumbers, from, near)
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for index = 1, math.min(#kinds, maxShown()) do
		local look = LOOKS[(lookNumbers[index] or index) % #LOOKS + 1]
		local base = template(look)
		if base then
			local figure = base:Clone() :: Model
			figure.Name = `Customer{index}`
			local humanoid = figure:FindFirstChildOfClass("Humanoid")
			local root = figure:FindFirstChild("HumanoidRootPart")
			local height = if humanoid
					and root
					and root:IsA("BasePart")
				then (humanoid :: Humanoid).HipHeight + (root :: BasePart).Size.Y / 2
				else 3
			figure:PivotTo(queueSpot(index, slot) * CFrame.new(0, height, 0))
			if root and root:IsA("BasePart") then
				(root :: BasePart).Anchored = true
			end
			local carrier = carrierFor(
				figure,
				figure:FindFirstChild("RightGripAttachment", true),
				kinds[index],
				lookNumbers[index] or index,
				#LOOKS,
				counterOn()
			)
			if carrier then
				carrier.Parent = figure
			end
			if counterOn() then
				local cat = counterCat(
					kinds[index],
					lookNumbers[index] or index,
					index,
					catSpot(index, slot)
				)
				if cat then
					cat.Parent = figure
				end
			end
			figure:SetAttribute("CatKind", kinds[index])
			setPlace(figure, index, slot)
			figure.Parent = folder
		end
	end
	return folder
end

-- (switch lineReuse) Redraws a drawn townsfolk line in place (issues 571 and 570): a customer still in the line keeps
-- their figure and, when their place changed, walks there from where they stand after STEP_UP_DELAY, so they never
-- step into a leaver's spot while the leaver walks off; a new customer is added on the pavement and walks in; one
-- who left is taken away. Nothing else is rebuilt, so no other figure blinks or arrives late on any screen.
local function redrawInPlace(player: Player, slot: number, line: LineLooks.Line, folder: Instance)
	local mine = (redraws[player] or 0) + 1
	redraws[player] = mine
	local drawn = table.move(line.looks, 1, math.min(#line.looks, maxShown()), 1, {})
	local byLook: { [number]: Instance } = {}
	for _, child in folder:GetChildren() do
		local look = child:GetAttribute(LOOK_ATTRIBUTE)
		if
			(child:IsA("Model") or isRecord(child))
			and type(look) == "number"
			and child:GetAttribute(LEAVING_ATTRIBUTE) ~= true
		then
			byLook[look] = child
		end
	end
	local now = Workspace:GetServerTimeNow()
	-- a newcomer waits on the pavement while anyone steps up, so they never reach a place before its customer has
	-- moved on from it (issue 628)
	local stepping = false
	for index, look in drawn do
		local figure = byLook[look]
		if
			figure
			and figure:GetAttribute("CatKind") == line.kinds[index]
			and figure:GetAttribute(PLACE_ATTRIBUTE) ~= index
		then
			stepping = true
		end
	end
	local walkIn = now + (if stepping then STEP_UP_DELAY else 0)
	local arrivals = 0
	-- (backStands) the look that came back with a put back; cleared when this redraw has drawn it, so a newer
	-- redraw that takes over while a figure loads still knows it
	local standing = returned[player]
	local kept: { [Instance]: boolean } = {}
	local stepUps: { { figure: Instance, index: number, mat: CFrame } } = {}
	local newcomers: { Instance } = {}
	-- (switch backClear, issue 3344) the customer back from a put back, drawn once their place is clear
	local clearing = standing ~= nil and LiveFlags.isOn(CounterRules.BACK_CLEAR_FLAG)
	local backFigure: Instance? = nil
	local backMat: CFrame? = nil
	for index, look in drawn do
		local mat = queueSpot(index, slot)
		local kind = line.kinds[index]
		local figure = byLook[look]
		if figure and figure:GetAttribute("CatKind") == kind then
			kept[figure] = true
			if figure:GetAttribute(PLACE_ATTRIBUTE) ~= index then
				table.insert(stepUps, { figure = figure, index = index, mat = mat })
			end
			continue
		end
		-- (switch backStands, issue 2000) the customer whose cat was put back stands at their place at once, their
		-- cat on the counter: no walk in from the street and no crate, which read as a new customer every time
		local stands = standing ~= nil and look == standing
		local entry, join, kerb = walkInStart(slot, startsNear(player))
		local made = townsfolkFor(look, kind, if stands then mat else entry, index, slot)
		if redraws[player] ~= mine then
			if made then
				made:Destroy()
			end
			for _, other in newcomers do
				other:Destroy()
			end
			return -- a newer redraw took over while this one loaded a figure
		end
		if made then
			setPlace(made, index, slot)
			made:SetAttribute(LOOK_ATTRIBUTE, look)
			if stands then
				settleCat(made, mat, nil, slot) -- drawn at their place, as buildTownsfolk draws one who was there
				if clearing then
					backFigure = made
					backMat = mat
				end
			else
				sendWalk(made, entry, mat, walkIn + arrivals * WalkRules.FILE_GAP, slot, join, kerb)
				made:SetAttribute(WalkRules.FILE_ATTRIBUTE, true)
				settleCat(made, mat, walkIn + arrivals * WalkRules.FILE_GAP, slot)
				arrivals += 1
			end
			kept[made] = true
			table.insert(newcomers, made)
		end
	end
	-- One pass with no yield (issue 571): the newcomers come, who went is taken away and the rest step up, so every
	-- device gets the whole change in the same frame and the line never counts one short or one over. The newcomers are
	-- parented first: a device applies the changes in the order they were made, and a new figure is many parts, so a
	-- removal sent ahead of it showed the line one short for a frame on a worker take (Review-QA's recheck on 2a34a8e).
	if returned[player] == standing and backFigure == nil then
		returned[player] = nil
	end
	for _, made in newcomers do
		if made ~= backFigure then
			made.Parent = folder
		end
	end
	for _, child in folder:GetChildren() do
		if kept[child] then
			continue
		end
		if lingering[child] then
			lingering[child] = nil
			task.delay(LEAVE_LINGER, function()
				if child.Parent then
					child:Destroy()
				end
			end)
		else
			child:Destroy()
		end
	end
	-- (backClear) with a put back the others step back at once, so the returning customer's place clears soonest
	local stepAt = if backFigure then now else now + STEP_UP_DELAY
	local movers: { CounterRules.Mover } = {}
	for _, step in stepUps do
		-- read before WalkTo and WalkAt change: where the new walk starts
		local here = standsAt(step.figure, now)
		if backFigure then
			local speed = step.figure:GetAttribute("WalkSpeed")
			local to = step.mat.Position
			table.insert(movers, {
				from = here,
				to = to,
				seconds = WalkRules.duration(
					Vector3.new(to.X - here.X, 0, to.Z - here.Z).Magnitude,
					if type(speed) == "number" then speed else nil
				),
			})
		end
		local known: Vector3? = walkFrom[step.figure]
		if known == nil then
			local figure = step.figure
			figure.Destroying:Once(function()
				walkFrom[figure] = nil
			end)
		end
		walkFrom[step.figure] = here
		setPlace(step.figure, step.index, slot)
		-- (switch counterCrate) the crate follows the customer to their new place (Sync's QA of PR 762: it stayed at
		-- the place they came in at). Still walking in with it: it goes down when they reach the new mat instead.
		local cat = step.figure:FindFirstChild(CounterRules.CAT_NAME)
		if cat and crateOn() then
			local setAt = cat:GetAttribute(CounterRules.SET_ATTRIBUTE)
			if type(setAt) == "number" and now < setAt then
				settleCat(step.figure, step.mat, stepAt, slot, here)
			else
				cat:SetAttribute(CounterRules.CRATE_SPOT_ATTRIBUTE, crateSpot(step.index, slot))
			end
		end
		step.figure:SetAttribute(WalkRules.FILE_ATTRIBUTE, nil)
		-- the start time is set last: a client starts the walk when it changes
		-- a step up along the counter never crosses the front wall, but it is sent like every other walk
		local standing = if step.figure:IsA("Model")
			then (step.figure :: Model):GetPivot()
			else step.mat
		if LiveFlags.isOn(WalkRules.DOOR_FLAG) then
			-- (doorWalk) a customer still walking in steps up from where they are on that walk, maybe still outside:
			-- a device-built one's record has no pivot, so this was their new place, inside, and the doorway was
			-- left off: they walked straight through the front wall
			standing = CFrame.new(here) * step.mat.Rotation
		end
		sendWalk(step.figure, standing, step.mat, stepAt, slot)
	end
	local back, at = backFigure, backMat
	if back and at then
		local wait = CounterRules.backWait(at.Position, movers, WalkRules.eased)
		local function place()
			if returned[player] == standing then
				returned[player] = nil
			end
			back.Parent = folder
		end
		if wait <= 0 then
			place()
		else
			task.delay(wait, function()
				-- a newer redraw drew the line again without this one: it is not needed
				if redraws[player] ~= mine or folder.Parent == nil then
					back:Destroy()
					return
				end
				place()
			end)
		end
	end
	shown[player] = drawn
end

local function draw(player: Player)
	-- (switch lineSwap) the old line stays until the new one is built, so it never blinks empty (issue 571)
	local swap = LiveFlags.isOn(SWAP_FLAG)
	if not swap then
		clear(player)
	end
	local line = lines[player]
	local plot = folderOf(player)
	local slot = SpaLayout.slotOf(player)
	if
		line == nil
		or plot == nil
		or slot == nil
		-- until the server's first read every switch says "off" or is half way in: a line drawn then was built the
		-- old way and replaced once for each switch that arrived (issue 1579: the whole line blinked on a new server)
		or not LiveFlags.read()
		or not LiveFlags.isOn(FLAG)
		or not LiveFlags.isOn(CUSTOMERS_FLAG)
	then
		clear(player)
		shown[player] = nil
		return
	end
	local _, current = folderOf(player)
	if current and LiveFlags.isOn(REUSE_FLAG) and LiveFlags.isOn(TOWNSFOLK_FLAG) then
		redrawInPlace(player, slot, line, current)
		return
	end
	local drawn = table.move(line.looks, 1, math.min(#line.looks, maxShown()), 1, {})
	local folder = buildFolder(
		slot,
		line.kinds,
		line.looks,
		LineLooks.cameFrom(shown[player], drawn),
		startsNear(player)
	)
	-- template() may have yielded: draw only if this is still the newest queue.
	if lines[player] ~= line or folderOf(player) ~= plot then
		folder:Destroy()
		return
	end
	if swap then
		clear(player) -- the old line goes in the same frame the new one comes
	end
	folder.Parent = plot
	shown[player] = drawn
end

-- Called by SpaService with the player's queue, front first. Customers already known keep their looks
-- (LineLooks.show); the line before a serve or a pick was already moved by `served` or `picked`.
-- (switch counterDirt, issue 1171) The dirt level of each customer's cat in the line about to be shown (the customer
-- at the door first, as in showQueue's kinds). Call it before showQueue, so figures trim as they take their place,
-- then trimDrawn after it for figures drawn before the switch went on.
function FigureService.setDirt(player: Player, dirts: { number })
	local slot = SpaLayout.slotOf(player)
	if slot ~= nil then
		dirtBySlot[slot] = { player = player, dirts = table.clone(dirts) }
	end
end

-- (switch counterDirt) Trims every drawn figure's cats to the stored dirts by its place now (after showQueue).
function FigureService.trimDrawn(player: Player)
	local slot = SpaLayout.slotOf(player)
	if slot == nil then
		return
	end
	local _, folder = folderOf(player)
	if folder == nil or not LiveFlags.isOn(CounterRules.DIRT_FLAG) then
		return
	end
	for _, figure in folder:GetChildren() do
		local index = figure:GetAttribute(PLACE_ATTRIBUTE)
		if type(index) == "number" and figure:GetAttribute(LEAVING_ATTRIBUTE) ~= true then
			trimShown(figure, index, slot)
		end
	end
end

function FigureService.showQueue(player: Player, kinds: { string })
	local clean: { string } = {}
	for _, kind in kinds do
		if CatRules.rarityOf(kind) then
			table.insert(clean, kind)
		end
	end
	-- (switch lineVariety, issue 3036) a new customer wears a townsfolk nobody else in the spa does
	local line = LineLooks.show(
		lines[player],
		clean,
		if LiveFlags.isOn(LineLooks.FLAG) then #TOWNSFOLK else nil
	)
	lines[player] = line
	-- A resend of the same townsfolk leaves them be, so one walking in is not set back on their mat.
	local before = shown[player]
	local _, folder = folderOf(player)
	if LiveFlags.isOn(TOWNSFOLK_FLAG) and before and folder then
		local same = #before == math.min(#line.looks, maxShown())
		for index, look in before do
			same = same and line.looks[index] == look
		end
		if same then
			return
		end
	end
	task.spawn(draw, player)
end

-- Called by SpaService when the front customer hands over their cat (`kind`), before the line is refilled and
-- resent: that customer and their look leave, and everyone behind keeps theirs as they move up.
function FigureService.served(player: Player, kind: string)
	local before = lines[player]
	local line = LineLooks.served(before, kind)
	if line then
		-- (switch catBack) who it was, should the player put the cat back (FigureService.back)
		local look: number? = if before then before.looks[1] else nil
		if look ~= nil then
			lastServed[player] = { kind = kind, look = look }
		else
			lastServed[player] = nil
		end
		lines[player] = line -- a new table, so a draw still building the old line sees it is stale
	end
end

-- (switch catBack, issue 1930) Called by SpaService when the player put the cat of `kind` back at place `index` of
-- the line as shown, before it resends the line: the customer who was served last comes back there with their own
-- look. When it was somebody else's cat (nothing remembered) the next showQueue gives them a new look.
function FigureService.back(player: Player, kind: string, index: number)
	local was = lastServed[player]
	lastServed[player] = nil
	if was == nil or was.kind ~= kind then
		return
	end
	local line = LineLooks.back(lines[player], kind, was.look, index)
	if line then
		lines[player] = line
		if LiveFlags.isOn(BACK_STANDS_FLAG) then
			returned[player] = was.look
		end
	end
end

-- Called by SpaService when the player picked the customer at `index` to go next (switch queuePick), before it
-- resends the line: that customer's look goes to the front with their cat, so the figures don't swap cats.
function FigureService.picked(player: Player, index: number)
	local line = LineLooks.picked(lines[player], index)
	if line then
		lines[player] = line
	end
end

-- True while the line is redrawn in place (lineReuse with townsfolk): SpaService then tells the device of a leave
-- (CustomerLeft) after the redraw, and the leaver's figure lingers for it (`left` with `linger`).
function FigureService.inPlace(): boolean
	return LiveFlags.isOn(REUSE_FLAG) and LiveFlags.isOn(TOWNSFOLK_FLAG)
end

-- Called by SpaService when the customer at `index` of the line as shown leaves without being served (switch
-- heartBar) or is taken by a worker, before it resends the line: they and their look go, and everyone behind moves
-- up. `linger` (a customer who left, in place): the figure stays LEAVE_LINGER after the redraw for the walk off copy.
function FigureService.left(player: Player, index: number, linger: boolean?)
	local _, folder = folderOf(player)
	-- With lineReuse the leaver's figure stays until the redraw, which takes it away in the same frame the newcomer comes,
	-- so the line never counts one short for a frame (bug hunt B4); the device hides it beside its walk off copy itself
	-- (Effects/CustomerLeave, #612).
	if folder and FigureService.inPlace() then
		for _, figure in folder:GetChildren() do
			if
				figure:GetAttribute(PLACE_ATTRIBUTE) == index
				and figure:GetAttribute(LEAVING_ATTRIBUTE) ~= true
			then
				-- never taken for a newcomer with the same look; its place stays, for CustomerLeft's copy on the device
				figure:SetAttribute(LEAVING_ATTRIBUTE, true)
				if figure:IsA("Model") or isRecord(figure) then
					packCat(figure) -- (switch counterLine) they take their cat off the counter with them
				end
				IdleRules.clearIn(figure) -- (switch catIdles) a leaving customer's cat is busy
				if isRecord(figure) then
					figure:SetAttribute(LineRecord.CALM, true) -- the device clears the cats it built
				end
				if linger and not lingering[figure] then
					lingering[figure] = true
					figure.Destroying:Once(function()
						lingering[figure] = nil
					end)
				end
			end
		end
	elseif folder and LiveFlags.isOn(SWAP_FLAG) then
		-- (switch lineSwap) the leaver's figure goes now: CustomerLeft went first, so their device already made the
		-- walk off copy, and the real figure is not shown beside it until the line is redrawn (issue 571)
		for _, figure in folder:GetChildren() do
			if figure:GetAttribute(PLACE_ATTRIBUTE) == index then
				figure:Destroy()
			end
		end
	end
	local line = LineLooks.left(lines[player], index)
	if line then
		lines[player] = line
	end
end

-- Puts each waiting customer's heart bar, 0 to 1, on their figure as HeartFill (switch heartBar), in the order of the
-- line as shown, for Motion-FX's mood poses and the client's grumpy moment. A figure not drawn yet gets it next time.
function FigureService.setHearts(player: Player, fills: { number })
	local _, folder = folderOf(player)
	if folder == nil then
		return
	end
	for _, figure in folder:GetChildren() do
		local place = figure:GetAttribute(PLACE_ATTRIBUTE)
		local fill = if type(place) == "number" then fills[place] else nil
		if figure:GetAttribute(HeartRules.FILL_ATTRIBUTE) ~= fill then
			figure:SetAttribute(HeartRules.FILL_ATTRIBUTE, fill)
		end
	end
end

-- StreetLoadService's stand-in lines by slot: a fresh redraw takes every line away, and puts these back (Review-QA
-- on PR 1620: the stand-ins went and StreetLoadService still counted them as there).
local standIns: { [number]: { string } } = {}

-- Draws a full door line of `kinds` in plot `slot` whatever the switches say, replacing what is there. Only for
-- StreetLoadService's frame check on a full street; a player's own line goes through showQueue.
function FigureService.drawSlot(slot: number, kinds: { string })
	FigureService.clearSlot(slot)
	standIns[slot] = kinds
	local folder = buildFolder(slot, kinds, lookRun(slot, #kinds))
	-- buildFolder may have yielded: skip if a player took the slot meanwhile, so no stand-in lands in their plot.
	local taken = false
	for _, player in Players:GetPlayers() do
		if SpaLayout.slotOf(player) == slot then
			taken = true
		end
	end
	local plot = SpaLayout.plotModel(slot)
	if
		taken
		or plot == nil
		or plot:FindFirstChild(FOLDER_NAME)
		or plot:FindFirstChild(LineRecord.FOLDER)
	then
		folder:Destroy()
		if taken then
			standIns[slot] = nil
		end
		return
	end
	folder.Parent = plot
end

function FigureService.clearSlot(slot: number)
	standIns[slot] = nil
	clearPlot(SpaLayout.plotModel(slot))
end

local function drawAll()
	for _, player in Players:GetPlayers() do
		task.spawn(draw, player)
	end
end

-- Switches change in bursts (the first read of a new server, a publish that turns several on): every change asks
-- for a redraw here and one runs, at the end of the frame, so no line is taken away and built again once for each
-- switch. `fresh` takes the lines away first (figures to records or back, or a counter dressed another way);
-- without it a line is redrawn in place and every customer already there is kept.
local redrawQueued = false
local redrawFresh = false
local function redrawSoon(fresh: boolean)
	redrawFresh = redrawFresh or fresh
	if redrawQueued then
		return
	end
	redrawQueued = true
	task.defer(function()
		redrawQueued = false
		local wasFresh = redrawFresh
		redrawFresh = false
		if not LiveFlags.read() then
			return -- nothing is drawn yet; the first read asks again
		end
		if wasFresh then
			for slot = 1, SpaLayout.PLOT_COUNT do
				clearPlot(SpaLayout.plotModel(slot))
			end
			for _, player in Players:GetPlayers() do
				shown[player] = nil
			end
			for slot, kinds in table.clone(standIns) do
				task.spawn(FigureService.drawSlot, slot, kinds)
			end
		end
		drawAll()
	end)
end

-- (switch helperFetch, issue 884) A helper takes the cat at shown place `index`: its cat on the counter is lifted out of
-- its customer's figure (so the customer leaves without it, and no take prompt finds it), parented to nothing and
-- returned with where it sits, for WorkerService to keep there until the helper picks it up. With no cat on the
-- counter (counterLine off: the cat is in the carrier), only the customer's spot is returned. (nil, nil) with no figure.
function FigureService.handOver(player: Player, index: number): (Model?, CFrame?)
	local _, folder = folderOf(player)
	if folder == nil then
		return nil, nil
	end
	for _, figure in folder:GetChildren() do
		if
			(figure:IsA("Model") or isRecord(figure))
			and figure:GetAttribute(PLACE_ATTRIBUTE) == index
			and figure:GetAttribute(LEAVING_ATTRIBUTE) ~= true
		then
			-- where the cat sits on this player's screen: on the server every counter cat and figure keeps its holding
			-- spot on the pavement, and only clients seat them (Sync on 844315b: every helper walked to the door)
			local slot = SpaLayout.slotOf(player)
			local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
			if isRecord(figure) then
				-- (switch localCustomers) the cat on the counter is each device's own: the helper's cat is built here, on
				-- the spot, as that cat looked (its kind and its dirt), and the devices let theirs go
				if cat == nil then
					return nil, if slot then queueSpot(index, slot) else pivotOf(figure)
				end
				local at = LineRecord.frame(cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE))
					or (if slot then catSpot(index, slot) else pivotOf(figure))
				local kind = cat:GetAttribute(CounterRules.KIND_ATTRIBUTE)
				local look = cat:GetAttribute(CounterRules.LOOK_ATTRIBUTE)
				figure:SetAttribute(LineRecord.HAS_CAT, nil)
				cat:Destroy()
				local made = if type(kind) == "string"
					then counterCat(kind, if type(look) == "number" then look else 0, index, at)
					else nil
				if made == nil then
					return nil, at
				end
				local level = DirtRules.levelOf(figure:GetAttribute(LineRecord.DIRT))
				if level then
					DirtRules.trim(made, level)
					made:SetAttribute(DirtRules.ATTRIBUTE, level)
				end
				made:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
				IdleRules.mark(made, nil, false) -- taken: busy from here
				return made, at
			end
			if cat and cat:IsA("Model") then
				local model = cat :: Model
				local seat: unknown = model:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE)
				local at = if typeof(seat) == "CFrame"
					then seat :: CFrame
					elseif slot then catSpot(index, slot)
					else model:GetPivot()
				model:SetAttribute(CounterRules.PLACE_ATTRIBUTE, nil)
				IdleRules.mark(model, nil, false) -- taken: busy from here
				model.Parent = nil
				-- seated there for every client, as the helper's cat left on the counter until the pick up
				model:PivotTo(at)
				return model, at
			end
			return nil, if slot then queueSpot(index, slot) else pivotOf(figure)
		end
	end
	return nil, nil
end

-- (switch helperReach, issues 4194 and 4195) Where a helper stops for the cat at shown place `index`: where handOver
-- would say the cat sits (its counter spot, else its customer's place), with nothing taken or changed. Nil with no
-- customer drawn there.
function FigureService.reachSpot(player: Player, index: number): CFrame?
	local _, folder = folderOf(player)
	if folder == nil then
		return nil
	end
	local slot = SpaLayout.slotOf(player)
	for _, figure in folder:GetChildren() do
		if
			(figure:IsA("Model") or isRecord(figure))
			and figure:GetAttribute(PLACE_ATTRIBUTE) == index
			and figure:GetAttribute(LEAVING_ATTRIBUTE) ~= true
		then
			local cat = figure:FindFirstChild(CounterRules.CAT_NAME)
			if cat == nil then
				return if slot then queueSpot(index, slot) else pivotOf(figure)
			end
			local seat: unknown = cat:GetAttribute(CounterRules.SPOT_AT_ATTRIBUTE)
			return (if isRecord(figure) then LineRecord.frame(seat) else nil)
				or (if typeof(seat) == "CFrame" then seat :: CFrame else nil)
				or (if slot then catSpot(index, slot) else pivotOf(figure))
		end
	end
	return nil
end

-- (switch helperReach) Whether the customer at shown place `place` stands at their place: their walk in or their step
-- up is over. A helper leaves a cat alone until then, because its counter spot is where the customer is going, not
-- where they and the cat are seen (the place changes at once, the step up starts STEP_UP_DELAY later). True with no
-- such customer drawn: SpaService's own checks decide then.
function FigureService.standing(player: Player, place: number): boolean
	local _, folder = folderOf(player)
	if folder == nil then
		return true
	end
	local HelperReachRules = require(Shared:WaitForChild("HelperReachRules"))
	local now = Workspace:GetServerTimeNow()
	for _, figure in folder:GetChildren() do
		if
			figure:GetAttribute(PLACE_ATTRIBUTE) == place
			and figure:GetAttribute(LEAVING_ATTRIBUTE) ~= true
		then
			local to = figure:GetAttribute(WalkRules.TO_ATTRIBUTE)
			local at = figure:GetAttribute(WalkRules.AT_ATTRIBUTE)
			if typeof(to) ~= "CFrame" or type(at) ~= "number" then
				return true
			end
			local from = walkFrom[figure] or pivotOf(figure).Position
			local speed = figure:GetAttribute("WalkSpeed")
			local duration = WalkRules.duration(
				WalkRules.routeDistance(routeOf(figure, from, (to :: CFrame).Position)),
				if type(speed) == "number" then speed else nil
			)
			return HelperReachRules.stands(now - at, duration)
		end
	end
	return true
end

-- (switch counterLine) Where the cat at shown place `index` sits on the counter in plot `slot`, for SpaService's reach
-- check on a take.
function FigureService.counterCatSpot(index: number, slot: number): CFrame
	return catSpot(index, slot)
end

-- (switch emptyMatHide, issue 3131) The counter places of `player`'s line where a cat sits now (set down, not packed
-- for a leave, not taken), as a set, for CounterMatService. Nil while the counter line is off: the mats then are
-- nobody's seats and stay as they are.
function FigureService.seatedPlaces(player: Player): { [number]: boolean }?
	if not counterOn() then
		return nil
	end
	local seated: { [number]: boolean } = {}
	local _, folder = folderOf(player)
	if folder == nil then
		return seated
	end
	local now = Workspace:GetServerTimeNow()
	for _, figure in folder:GetChildren() do
		local cat = if figure:GetAttribute(LEAVING_ATTRIBUTE) == true
			then nil
			else figure:FindFirstChild(CounterRules.CAT_NAME)
		local place = if cat
			then CounterRules.seatedPlace(
				cat:GetAttribute(CounterRules.PLACE_ATTRIBUTE),
				cat:GetAttribute(CounterRules.SET_ATTRIBUTE),
				now
			)
			else nil
		if place then
			seated[place] = true
		end
	end
	return seated
end

-- (switch counterCrate) Whether the cat at shown counter place `place` of `player`'s line sits on the counter yet, so
-- it can be taken. True with no such cat drawn (counterCrate off, or the figures not drawn): SpaService's own checks
-- decide then.
function FigureService.counterSettled(player: Player, place: number, early: boolean?): boolean
	local _, folder = folderOf(player)
	if folder == nil then
		return true
	end
	for _, item in folder:GetDescendants() do
		if
			item.Name == CounterRules.CAT_NAME
			and item:GetAttribute(CounterRules.PLACE_ATTRIBUTE) == place
		then
			-- `early` (switch takeOnSit, issue 3217): the player's own take, once the cat sits
			return CounterRules.takeable(
				item:GetAttribute(CounterRules.READY_ATTRIBUTE),
				Workspace:GetServerTimeNow(),
				early
			)
		end
	end
	return true
end

function FigureService.Init(_services: { [string]: any }) end

function FigureService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		clear(player)
		lines[player] = nil
		lastServed[player] = nil
		returned[player] = nil
		shown[player] = nil
		redraws[player] = nil
		for slot, entry in dirtBySlot do
			if entry.player == player then
				dirtBySlot[slot] = nil
			end
		end
	end)
	ReplicatedStorage:GetAttributeChangedSignal(SpaLayout.PLACED_ATTRIBUTE):Connect(drawAll)
	for _, flag in { FLAG, CUSTOMERS_FLAG, TOWNSFOLK_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				redrawSoon(false)
			end)
	end
	-- figures to records or back, records that name the other model, or the counter on or off (which changes how
	-- every figure is dressed): every line is taken away under both names and drawn again, once however many of
	-- these changed together
	for _, flag in
		{
			LineRecord.FLAG,
			LineRecord.FLAT_FLAG,
			CounterRules.FLAG,
			CarryRules.FLAG,
			CounterRules.CRATE_FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				redrawSoon(true)
			end)
	end
	-- the first read: the lines are drawn for the first time, once, with every switch known
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.READ_ATTRIBUTE):Connect(function()
		redrawSoon(true)
	end)
end

return FigureService
