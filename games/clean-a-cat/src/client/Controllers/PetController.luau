--!strict
-- PetController: every player's pets on this device (CrateRules, issues 511 and 512). The server shows the pet in each
-- slot as the Player attribute Pet_<slot> = "<kind>:<star>": the player's own pet walks beside them, a worker's sits
-- beside that worker's station in its owner's plot. Model-Agent's CleanACat_Pet_<kind> at its PetScale, with the
-- star pieces above its star taken off. Cosmetic only; nothing here changes the game. Fires Moments.PetStarUp on the
-- owner's device when a fuse lands (PetFused).
-- Behind the LiveFlags switch `pets`.
-- (switch petWalk, issue 1279) A following pet walks: it turns to face where it goes, its legs step in Effects/PetGait's
-- gait with a small body bob, and standing it breathes and swishes its tail, its feet staying on the floor.
-- (switch helperPetFollow, issue 1861) a helper's pet follows the helper off their stand (Effects/PetFollow).
-- (switch petBeside, issue 3412) at the stand a helper's pet stands at the helper's side, clear of the tub
-- (PetBesideRules).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local PetBesideRules = require(Shared:WaitForChild("PetBesideRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local Effects = require(script.Parent.Parent:WaitForChild("Effects"))
local PetFollow = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PetFollow"))
local PetGait = require(script.Parent.Parent:WaitForChild("Effects"):WaitForChild("PetGait"))
local PetOutfit = require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("PetOutfit"))
local TURN_RATE = 10 -- per second: how fast a walking pet turns to face its way
local SPEED_RATE = 6 -- per second: how fast its measured speed follows the real one

local FOLDER_NAME = "CleanACat_Pets"
local BESIDE = CFrame.new(2.4, 0, 1.2) -- from the player's feet: a little behind and to the right
local BESIDE_STATION = CFrame.new(2.4, 0, -1.6) -- from a worker's station spot, in front to the right
-- A second slot's pet (the Second pet slot pass, issue 518) stands on the other side.
local BESIDE_SECOND = CFrame.new(-2.4, 0, 1.2)
local BESIDE_STATION_SECOND = CFrame.new(-2.4, 0, -1.6)
local FOLLOW_RATE = 8 -- how fast a pet catches up, per second
local FAR = 90 -- studs: a follower past this from the camera is not moved
local HIP = 3 -- studs from a character's root down to its feet

local PetController = {}

type Shown = {
	model: Model,
	look: string,
	outfit: string?, -- (passWear) what this pet was made wearing: dressOf's key
	owner: Player,
	slot: string,
	-- (petWalk) the rig, where it stands and faces without the gait's bob, how fast it goes, and its leg cycles
	rig: PetGait.Rig?,
	pos: Vector3?,
	facing: CFrame?,
	speed: number,
	stride: number,
}

local folder: Folder? = nil
local shown: { [string]: Shown } = {} -- by "<userId>:<slot>"
local stepping: RBXScriptConnection? = nil

local function cleanLook(raw: unknown): (string?, number)
	if type(raw) ~= "string" then
		return nil, 1
	end
	local kind, star = string.match(raw, "^(%a+):(%d)$")
	if kind == nil or CrateRules.rarityOf(kind) == nil then
		return nil, 1
	end
	return kind, math.clamp(tonumber(star) or 1, 1, CrateRules.MAX_STAR)
end

-- (switch passWear, issue 1883) The outfit `owner`'s pets wear now: the server's Player attribute, nil with the switch
-- off or for anything that is not an outfit.
local function outfitOf(owner: Player): string?
	if not LiveFlags.isOn(PassWearRules.FLAG) then
		return nil
	end
	return PassWearRules.outfitOf(owner:GetAttribute(PassWearRules.OUTFIT_ATTRIBUTE))
end

-- (petAccessories, issue 2995) Everything `owner`'s pets wear, by pet kind (outfit, face, back), and one key for it
-- (nil for nothing) that tells when a pet must be made again. Face and back only with that switch on.
-- (wearSlots, issue 3768) and the outfit round the neck (PassWearRules.NECK) beside the hat, with that switch on.
type Dress = { [string]: string }
local DRESS_KEYS = table.freeze({
	PassWearRules.OUTFIT,
	PassWearRules.NECK,
	PassWearRules.FACE,
	PassWearRules.BACK,
}) :: { string }
local function dressOf(owner: Player): (Dress, string?)
	local dress: Dress = {}
	local outfit = outfitOf(owner)
	if outfit then
		dress[PassWearRules.OUTFIT] = outfit
	end
	if LiveFlags.isOn(PassWearRules.FLAG) and LiveFlags.isOn(PassWearRules.SLOT_FLAG) then
		local neck = PassWearRules.outfitOf(owner:GetAttribute(PassWearRules.NECK_ATTRIBUTE))
		if neck then
			dress[PassWearRules.NECK] = neck
		end
	end
	if LiveFlags.isOn(PassWearRules.FLAG) and LiveFlags.isOn(PassWearRules.ACCESSORY_FLAG) then
		for _, kind in { PassWearRules.FACE, PassWearRules.BACK } do
			local id =
				PassWearRules.wornOf(kind, owner:GetAttribute(PassWearRules.ATTRIBUTES[kind]))
			if id then
				dress[kind] = id
			end
		end
	end
	local parts: { string } = {}
	for _, kind in DRESS_KEYS do
		table.insert(parts, dress[kind] or "")
	end
	return dress, if next(dress) == nil then nil else table.concat(parts, "|")
end

local function make(kind: string, star: number, dress: Dress): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local asset = if assets then assets:FindFirstChild(`CleanACat_Pet_{kind}`) else nil
	if not (asset and asset:IsA("Model")) then
		return nil
	end
	local pet = (asset :: Model):Clone() :: Model
	for _, piece in pet:GetDescendants() do
		local level = piece:GetAttribute("StarLevel")
		local aboveStar = piece:IsA("Model") and type(level) == "number" and level > star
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
	-- before the scale, so the outfit and the accessories are sized with the pet
	for _, wearKind in DRESS_KEYS do
		local id = dress[wearKind]
		if id then
			PetOutfit.put(pet, id, wearKind)
		end
	end
	local scale = pet:GetAttribute("PetScale")
	pet:ScaleTo((if type(scale) == "number" and scale > 0 then scale else 0.7) * PetFollow.SCALE)
	return pet
end

-- (switch petBeside, issue 3412) Where helper `id`'s staff model in `owner`'s plot stands, or nil.
local function staffAt(owner: Player, id: string): CFrame?
	local plot = SpaLayout.slotOf(owner)
	local model = if plot then SpaLayout.plotModel(plot) else nil
	local folder = if model then model:FindFirstChild(WorkerRules.FOLDER) else nil
	local station = if folder then folder:FindFirstChild(id) else nil
	if station == nil then
		return nil
	end
	for _, child in station:GetChildren() do
		if child:IsA("Model") and child:GetAttribute(WorkerRules.WASHING_ATTRIBUTE) ~= nil then
			return (child :: Model):GetPivot()
		end
	end
	return nil
end

-- Where the pet in `slot` of `owner` should stand now, or nil when there is nowhere.
local function target(owner: Player, slot: string): CFrame?
	if slot == CrateRules.PLAYER_SLOT or slot == CrateRules.PLAYER_SLOT .. "2" then
		local character = owner.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			local at = (root :: BasePart).CFrame
			local beside = if slot == CrateRules.PLAYER_SLOT then BESIDE else BESIDE_SECOND
			return CFrame.new(at.Position - Vector3.new(0, HIP, 0)) * at.Rotation * beside
		end
		return nil
	end
	local id, number = string.match(slot, "^(%a+)(%d)$")
	local info = if id then WorkerRules.WORKERS[id] else nil
	local plot = SpaLayout.slotOf(owner)
	if info == nil or plot == nil then
		return nil
	end
	local home = SpaLayout.slotSpot(info.spot, plot)
		* (if number == "2" then BESIDE_STATION_SECOND else BESIDE_STATION)
	-- (switch petBeside, issue 3412) at the stand, the pet stands at the helper's own side, not against the tub
	if id and LiveFlags.isOn(PetBesideRules.FLAG) then
		local staff = staffAt(owner, id)
		if staff then
			local spot, ahead = PetBesideRules.beside(
				staff.Position,
				staff.LookVector,
				home.Position.Y,
				number == "2"
			)
			home = CFrame.lookAt(spot, spot + ahead)
		end
	end
	-- (switch helperPetFollow, issue 1861) while the helper walks off their stand, the pet trails behind them
	if id and LiveFlags.isOn(PetFollow.FLAG) then
		local follow = PetFollow.target(owner, id, number == "2", home)
		if follow then
			return follow
		end
	end
	return home
end

local function drop(key: string)
	local entry = shown[key]
	shown[key] = nil
	if entry then
		entry.model:Destroy()
	end
end

local function refresh(owner: Player)
	local prefix = `{owner.UserId}:`
	local wanted: { [string]: boolean } = {}
	local dress, outfit = dressOf(owner)
	if LiveFlags.isOn(CrateRules.FLAG) and folder then
		for name, value in owner:GetAttributes() do
			if
				string.sub(name, 1, #CrateRules.PET_ATTRIBUTE_PREFIX)
				~= CrateRules.PET_ATTRIBUTE_PREFIX
			then
				continue
			end
			local slot = string.sub(name, #CrateRules.PET_ATTRIBUTE_PREFIX + 1)
			local kind, star = cleanLook(value)
			if kind == nil then
				continue
			end
			local key = prefix .. slot
			wanted[key] = true
			local look = `{kind}:{star}`
			local entry = shown[key]
			if entry and entry.look == look and entry.outfit == outfit then
				continue
			end
			drop(key)
			local model = make(kind, star, dress)
			if model then
				-- kept even with nowhere to stand yet (no character or plot on a join): `step` puts it out once there is
				-- (issue 634: a pet already in the save never showed until its attribute changed)
				shown[key] = {
					model = model,
					look = look,
					outfit = outfit,
					owner = owner,
					slot = slot,
					rig = PetGait.build(model), -- measured as made, before it is ever moved or posed
					pos = nil,
					facing = nil,
					speed = 0,
					stride = 0,
				}
				local at = target(owner, slot)
				if at then
					model:PivotTo(at)
					model.Parent = folder
				end
			end
		end
	end
	for key in table.clone(shown) do
		if string.sub(key, 1, #prefix) == prefix and not wanted[key] then
			drop(key)
		end
	end
end

local function step(dt: number)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local blend = 1 - math.exp(-FOLLOW_RATE * dt)
	local walking = LiveFlags.isOn(PetGait.FLAG)
	local still = Effects.reducedMotion()
	for _, entry in shown do
		local at = target(entry.owner, entry.slot)
		if at == nil then
			continue
		end
		if entry.model.Parent ~= folder then
			entry.model:PivotTo(at) -- its first place to stand
			entry.model.Parent = folder
			continue
		end
		local now = entry.model:GetPivot()
		if (now.Position - eye).Magnitude > FAR then
			continue
		end
		local rig = entry.rig
		if rig and walking and dt > 0 then
			local from = entry.pos or now.Position
			local facing = entry.facing or now.Rotation
			local pos = from:Lerp(at.Position, blend)
			local moved = Vector3.new(pos.X - from.X, 0, pos.Z - from.Z)
			local speed = moved.Magnitude / dt
			entry.speed += (speed - entry.speed) * (1 - math.exp(-SPEED_RATE * dt))
			-- on the move it faces its way; standing, it turns to the way its spot faces
			local want = if entry.speed > PetGait.MOVE_FROM and moved.Magnitude > 1e-4
				then CFrame.lookAt(Vector3.zero, moved.Unit)
				else at.Rotation
			facing = facing:Lerp(want, 1 - math.exp(-TURN_RATE * dt))
			local scale = entry.model:GetScale()
			entry.stride += entry.speed * dt / (PetGait.strideLength(entry.speed / scale) * scale)
			entry.pos, entry.facing = pos, facing
			local pose = PetGait.pose(entry.speed / scale, entry.stride, os.clock(), still)
			local body = PetGait.bodyFrame(
				rig,
				CFrame.new(pos + Vector3.yAxis * pose.bob * scale) * facing,
				pose
			)
			entry.model:PivotTo(body)
			PetGait.apply(rig, body, pose)
			continue
		end
		local was = entry.pos ~= nil
		entry.pos, entry.facing = nil, nil
		local next = now:Lerp(at, blend)
		entry.model:PivotTo(next)
		if rig and was then
			PetGait.rest(rig, next) -- petWalk went off mid-step: the legs, head and tail go back to rest once
		end
	end
end

local function watch(owner: Player)
	owner.AttributeChanged:Connect(function(name: string)
		if
			string.sub(name, 1, #CrateRules.PET_ATTRIBUTE_PREFIX)
				== CrateRules.PET_ATTRIBUTE_PREFIX
			or name == PassWearRules.OUTFIT_ATTRIBUTE
			or name == PassWearRules.FACE_ATTRIBUTE -- (petAccessories)
			or name == PassWearRules.BACK_ATTRIBUTE
			or name == PassWearRules.NECK_ATTRIBUTE -- (wearSlots)
		then
			refresh(owner)
		end
	end)
	refresh(owner)
end

local function setOn()
	local on = LiveFlags.isOn(CrateRules.FLAG)
	if on and folder == nil then
		local made = Instance.new("Folder")
		made.Name = FOLDER_NAME
		made.Parent = Workspace
		folder = made
		stepping = RunService.Heartbeat:Connect(step)
	elseif not on and folder then
		for key in table.clone(shown) do
			drop(key)
		end
		if stepping then
			stepping:Disconnect()
			stepping = nil
		end
		(folder :: Folder):Destroy()
		folder = nil
	end
	for _, owner in Players:GetPlayers() do
		refresh(owner)
	end
end

local function onFused(rawPet: unknown)
	if type(rawPet) ~= "table" then
		return
	end
	-- the redraw for the new star comes with the attribute; the moment goes on the pet as it is drawn
	task.defer(function()
		for _, entry in shown do
			if
				entry.owner == Players.LocalPlayer
				and entry.look == `{(rawPet :: any).kind}:{(rawPet :: any).star}`
			then
				Moments.PetStarUp:Fire(entry.model)
				return
			end
		end
	end)
end

function PetController.Init(_controllers: { [string]: any }) end

function PetController.Start()
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. CrateRules.FLAG)
		:Connect(setOn)
	-- (passWear) the outfits come and go with the switch
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PassWearRules.FLAG)
		:Connect(setOn)
	-- (petAccessories) and the accessories with theirs
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PassWearRules.ACCESSORY_FLAG)
		:Connect(setOn)
	-- (wearSlots) and the neck slot with its own
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PassWearRules.SLOT_FLAG)
		:Connect(setOn)
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(owner: Player)
		local prefix = `{owner.UserId}:`
		for key in table.clone(shown) do
			if string.sub(key, 1, #prefix) == prefix then
				drop(key)
			end
		end
	end)
	for _, owner in Players:GetPlayers() do
		watch(owner)
	end
	Remotes.event("PetFused").OnClientEvent:Connect(onFused)
	setOn()
end

return PetController
