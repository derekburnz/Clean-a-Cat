--!strict
-- WashShowController: other players see the cat a player washes (switch washShow, issue 5237; WashShowRules).
--   the washer's device   twice a second it reads the wash (ScrubController.watched, which only reads) and tells the
--                         server how far it is, only when that changed
--   every other device    near that spa: the same cat in the tub, its mud going, foam coming and going, the helpers'
--                         small bar over it (Effects/WorkerBar draws one for any cat with WorkerProgress), and the
--                         washer's arms rubbing. Never for this device's own player, who has the real one.
-- One spa at most is near at a time (GuestTubRules), so this is one cat and up to FOAM_BALLS a lather area of foam. A
-- look only: nothing collides, catches a ray or is tapped. Reduced Motion holds the arms still and skips the puffs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DirtRules = require(Shared:WaitForChild("DirtRules"))
local FriendWashRules = require(Shared:WaitForChild("FriendWashRules"))
local GuestTubRules = require(Shared:WaitForChild("GuestTubRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ScrubRules = require(Shared:WaitForChild("ScrubRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))
local WashShowRules = require(Shared:WaitForChild("WashShowRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local Client = script.Parent.Parent
local Carry = require(Client:WaitForChild("Effects"):WaitForChild("Carry"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local FoamCoat = require(Client:WaitForChild("Effects"):WaitForChild("FoamCoat"))
local HelperPuff = require(Client:WaitForChild("Effects"):WaitForChild("HelperPuff"))

local FOLDER = "WashShows" -- in Workspace
local WATCHED_FOLDER = "CleanACat_Fx_WatchedWash" -- the owner's view of a wash (Spa/WashWatch) draws that spa itself
local CAT_SCALE = 1.5 -- as the player's own tub (ScrubController)
local SEAT_HEIGHT = 1.5 -- a tub with no CatSeat, as ScrubController
local FOAM_BALLS = 2 -- on each lather area
local ARM_EASE = 4 -- a second
local ARMS = { forward = 62, rub = 13, inward = -10, elbow = 18, look = -14, lean = 8 } -- degrees (Carry.REACH)
local RUB_SECONDS = 0.7 -- one rub there and back

local WashShowController = {}

type Arms = { character: Model, turn: ((spec: { [string]: number }, weight: number) -> ())? }
type Scene = {
	id: number,
	slot: number,
	holder: Folder,
	cat: Model,
	level: number, -- the mud level shown
	areas: { BasePart }, -- the lather areas' slabs, in the order the foam grows
	foam: { { BasePart } }, -- by area; only the first ones have any
	arms: Arms?,
	armsIn: number, -- how much of the rub shows, 0 to 1
}

local me = Players.LocalPlayer
local scrub: any = nil
local scenes: { [Player]: Scene } = {}
local rubbing: RBXScriptConnection? = nil
local running = false
local sent = "" -- the last report
local foamNow = 0

local function template(name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found :: Model else nil
end

-- The washer's side.
local function report()
	local wash = if scrub then scrub.watched() else nil
	if wash == nil then
		sent, foamNow = "", 0
		return
	end
	local done, clean, foam = WashShowRules.report(wash.stage, wash.plan, wash.bar, wash.fill)
	foamNow = foam or foamNow
	local now = `{done} {clean} {foamNow}`
	if now ~= sent then
		sent = now
		Remotes.event(WashShowRules.REMOTE):FireServer(done, clean, foamNow)
	end
end

local function drop(who: Player)
	local scene = scenes[who]
	if scene then
		scenes[who] = nil
		scene.holder:Destroy()
	end
	if next(scenes) == nil and rubbing then
		rubbing:Disconnect()
		rubbing = nil
	end
end

type Area = { order: number, slab: BasePart }

local function slabsOf(cat: Model): { BasePart }
	local found: { Area } = {}
	for _, area in cat:GetDescendants() do
		local order: unknown = if area:IsA("Model") then area:GetAttribute(FoamCoat.ORDER) else nil
		if type(order) == "number" then
			local slab: BasePart? = nil
			for _, part in area:GetChildren() do
				if
					part:IsA("BasePart")
					and (slab == nil or part.Size.Magnitude > slab.Size.Magnitude)
				then
					slab = part :: BasePart
				end
			end
			if slab then
				table.insert(found, { order = order, slab = slab })
			end
		end
	end
	table.sort(found, function(a: Area, b: Area): boolean
		return a.order < b.order
	end)
	local out: { BasePart } = {}
	for _, entry in found do
		table.insert(out, entry.slab)
	end
	return out
end

-- Takes the mud and tangles above `level` off the cat; at 0 also those with no level of their own (Suds).
local function clean(cat: Model, level: number, puff: boolean)
	local gone: { Model } = {}
	for _, item in cat:GetDescendants() do
		if not item:IsA("Model") then
			continue
		end
		local dirty = ScrubRules.pieceNumber(item.Name, "Mud")
			or ScrubRules.pieceNumber(item.Name, "Tangle")
		if
			not DirtRules.keeps(DirtRules.pieceLevel(item), level)
			or (level <= 0 and dirty ~= nil)
		then
			table.insert(gone, item :: Model)
		end
	end
	if puff and not Comfort.reducedMotion() then
		HelperPuff.play(gone, level <= 0, cat)
	end
	for _, piece in gone do
		piece:Destroy()
	end
end

-- Where the cat sits in a tub that stands at `spot`: the tub model's own seat (every look has the same one).
local function seatAt(spot: CFrame): CFrame
	local tub = template(TubLookRules.BASE_ASSET)
	local seat = if tub then tub:FindFirstChild("CatSeat", true) else nil
	if tub and seat and seat:IsA("Attachment") then
		return spot * tub:GetPivot():ToObjectSpace((seat :: Attachment).WorldCFrame)
	end
	return spot * CFrame.new(0, SEAT_HEIGHT, 0)
end

local function rub(dt: number)
	local still = Comfort.reducedMotion()
	local swing = if still then 0 else math.sin(os.clock() / RUB_SECONDS * 2 * math.pi)
	for who, scene in scenes do
		local character = who.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if character == nil or root == nil or not root:IsA("BasePart") then
			scene.arms = nil
			continue
		end
		local arms = scene.arms
		if arms == nil or arms.character ~= character then
			arms = { character = character, turn = Carry.arms(character) }
			scene.arms, scene.armsIn = arms, 0
		end
		local away = (root :: BasePart).Position - scene.cat:GetPivot().Position
		local here = Vector3.new(away.X, 0, away.Z).Magnitude <= WashShowRules.ARMS_REACH
		scene.armsIn = math.clamp(scene.armsIn + (if here then dt else -dt) * ARM_EASE, 0, 1)
		local turn = (arms :: Arms).turn
		if turn and scene.armsIn > 0 then
			turn({
				shL = ARMS.forward + ARMS.rub * swing,
				shR = ARMS.forward - ARMS.rub * swing,
				spL = ARMS.inward,
				spR = ARMS.inward,
				elL = ARMS.elbow,
				elR = ARMS.elbow,
				neck = ARMS.look,
				waist = ARMS.lean,
			}, scene.armsIn)
		end
	end
end

local function build(who: Player, slot: number, show: WashShowRules.Show): Scene?
	local source = template(show.asset)
	if source == nil then
		return nil -- not here yet (a stashed cat comes back when it is needed): the next look tries again
	end
	local cat = source:Clone() :: Model
	for _, item in cat:GetDescendants() do
		if item:IsA("Model") and ScrubRules.pieceNumber(item.Name, "Fluff") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			local part = item :: BasePart
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
		end
	end
	local level = WashShowRules.level(show)
	if show.dirt > 0 then
		cat:SetAttribute(DirtRules.ATTRIBUTE, show.dirt) -- Effects/GrimeCoat reads it
	end
	clean(cat, level, false)
	cat:SetAttribute(WorkerRules.PROGRESS_ATTRIBUTE, show.done / WashShowRules.DONE)
	cat:ScaleTo(CAT_SCALE)
	cat:PivotTo(seatAt(SpaLayout.slotTubSpot(slot)))
	local home = Workspace:FindFirstChild(FOLDER)
	if home == nil then
		home = Instance.new("Folder")
		home.Name = FOLDER
		home.Parent = Workspace
	end
	local holder = Instance.new("Folder")
	holder.Name = "WashShow"
	holder.Parent = home
	local scene: Scene = {
		id = show.id,
		slot = slot,
		holder = holder,
		cat = cat,
		level = level,
		areas = slabsOf(cat),
		foam = {},
		arms = nil,
		armsIn = 0,
	}
	cat.Parent = holder
	scenes[who] = scene
	if rubbing == nil then
		rubbing = RunService.PreSimulation:Connect(rub)
	end
	return scene
end

local function foamUp(who: Player, scene: Scene, foam: number)
	local want = math.floor(#scene.areas * foam / WashShowRules.PARTS + 0.5)
	for index = #scene.foam + 1, want do
		local slab = scene.areas[index]
		local size = slab.Size
		local long = math.max(size.X, size.Y, size.Z)
		local along = if size.X == long
			then Vector3.xAxis
			elseif size.Y == long then Vector3.yAxis
			else Vector3.zAxis
		local balls: { BasePart } = {}
		for ball = 1, FOAM_BALLS do
			local at = along * long * ((ball - 0.5) / FOAM_BALLS - 0.5)
			table.insert(balls, FoamCoat.clump(slab, CFrame.new(at), long * 0.8, scene.holder, who))
		end
		scene.foam[index] = balls
	end
	for index = #scene.foam, want + 1, -1 do
		for _, ball in scene.foam[index] do
			FoamCoat.melt(ball, 0)
		end
		scene.foam[index] = nil
	end
end

-- The wash to draw at `who`'s tub now, and their plot.
local function wanted(who: Player, eye: Vector3, watched: unknown): (WashShowRules.Show?, number)
	local slot = if who == me then nil else SpaLayout.slotOf(who)
	if
		slot == nil
		or slot == watched
		or SpaLayout.plotModel(slot) == nil
		or who:GetAttribute(FriendWashRules.PROGRESS_ATTRIBUTE) ~= nil -- a friend's wash draws its own cat there
	then
		return nil, 0
	end
	local far = (SpaLayout.slotTubSpot(slot).Position - eye).Magnitude
	if not GuestTubRules.stands(far, scenes[who] ~= nil) then
		return nil, 0
	end
	return WashShowRules.read(who:GetAttribute(WashShowRules.ATTRIBUTE)), slot
end

local function look()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	local folder = Workspace:FindFirstChild(WATCHED_FOLDER)
	local watched = if folder then folder:GetAttribute("Slot") else nil
	for _, who in Players:GetPlayers() do
		local show, slot = wanted(who, eye, watched)
		local scene: Scene? = scenes[who]
		if scene and (show == nil or scene.id ~= show.id or scene.slot ~= slot) then
			drop(who)
			scene = nil
		end
		if show == nil then
			continue
		end
		local drawn: Scene? = scene or build(who, slot, show)
		if drawn == nil then
			continue
		end
		local now = drawn :: Scene
		local level = WashShowRules.level(show)
		if level < now.level then
			now.level = level
			clean(now.cat, level, true)
		end
		now.cat:SetAttribute(WorkerRules.PROGRESS_ATTRIBUTE, show.done / WashShowRules.DONE)
		foamUp(who, now, show.foam)
	end
end

local function refresh()
	if running or not LiveFlags.isOn(WashShowRules.FLAG) then
		return -- a running loop sees the switch go off by itself
	end
	running = true
	task.spawn(function()
		while LiveFlags.isOn(WashShowRules.FLAG) do
			report()
			look()
			task.wait(WashShowRules.EVERY)
		end
		for who in table.clone(scenes) do
			drop(who)
		end
		sent = ""
		running = false
	end)
end

function WashShowController.Init(controllers: { [string]: any })
	scrub = controllers.ScrubController
end

function WashShowController.Start()
	Players.PlayerRemoving:Connect(drop)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. WashShowRules.FLAG)
		:Connect(refresh)
	refresh()
end

return WashShowController
