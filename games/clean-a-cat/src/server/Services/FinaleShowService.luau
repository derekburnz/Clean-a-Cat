--!strict
-- FinaleShowService: the dream spa of the Main Quest's final scene (switch finaleShow, issue 5136; FinaleShowRules).
-- When a player's final scene is due it copies the building of their own plot, adds every show piece up to Level 3,
-- every build, the looks, the gold tub, three helpers, customers and cats, and puts the copy into that player's own
-- PlayerGui: only they get it, and their real spa, its save and the other players are never touched. Their device
-- stands it on a stage of its own for the scene (Effects/FinaleStage) and the server throws it away afterwards.
-- The models are copied here because the ones not built yet are kept in ServerStorage (AssetStashService), where a
-- device cannot see them. With the switch off, or a model missing, nothing is made and the scene shows the player's
-- own spa as before. No remote, nothing saved.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local ExpansionRules = require(Shared:WaitForChild("ExpansionRules"))
local FinaleShowRules = require(Shared:WaitForChild("FinaleShowRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local QuestFinaleRules = require(Shared:WaitForChild("QuestFinaleRules"))
local SolidWallRules = require(Shared:WaitForChild("SolidWallRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))
local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))
local WaitWindowRules = require(Shared:WaitForChild("WaitWindowRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local CounterLook = require(script.Parent.Parent.Util.CounterLook)
local SpaInside = require(script.Parent.Parent.Util.SpaInside)
local SpaOutside = require(script.Parent.Parent.Util.SpaOutside)
local SpaPlain = require(script.Parent.Parent.Util.SpaPlain)
local SpaShowService = require(script.Parent:WaitForChild("SpaShowService"))

local FinaleShowService = {}

-- What only works in the real spa: taken out of the copy.
local STRIPPED = table.freeze({ "LuaSourceContainer", "ProximityPrompt", "Sound", "ClickDetector" })

local function copyOf(name: string): Model?
	local asset = AssetStashService.find(name)
	return if asset and asset:IsA("Model") then (asset :: Model):Clone() :: Model else nil
end

-- A model called `name` standing at `at` in `into`; false when the game has no such model.
local function stand(name: string, at: CFrame, into: Instance, scale: number?): Model?
	local model = copyOf(name)
	if model then
		if scale then
			model:ScaleTo(scale)
		end
		model:PivotTo(at)
		model.Parent = into
	end
	return model
end

local function seatOf(model: Model): CFrame?
	local seat = model:FindFirstChild("CatSeat", true)
	return if seat and seat:IsA("Attachment") then (seat :: Attachment).WorldCFrame else nil
end

-- The building alone: the plot's own pieces, without what services keep standing in it (folders, a worn look). The show
-- pieces its level does not have yet come from SpaShowService, which holds them.
local function shell(plot: Model, slot: number): Model
	local spa = Instance.new("Model")
	spa.Name = FinaleShowRules.MODEL
	spa.WorldPivot = plot:GetPivot()
	local floor = plot:GetAttribute("FloorHeight")
	spa:SetAttribute("FloorHeight", floor)
	local pieces = SpaShowService.away(slot)
	for _, child in plot:GetChildren() do
		if
			not child:IsA("Folder")
			and child.Name ~= PassWearRules.THEME_MODEL
			and not child:IsA("LuaSourceContainer")
		then
			table.insert(pieces, child)
		end
	end
	for _, piece in pieces do
		local first, last = SpaTierRules.showTiers(piece.Name)
		if first == nil or SpaTierRules.pieceShown(first, last or first, SpaTierRules.MAX) then
			local copy = piece:Clone()
			copy:SetAttribute(FinaleShowRules.WAVE, FinaleShowRules.waveOf(first))
			copy.Parent = spa
		end
	end
	return spa
end

-- Every build the game offers, at its best, where CatalogueService stands it for a spa that has them all.
local function builds(spa: Model, slot: number)
	local all: { [string]: boolean } = {}
	for _, id in BuildRules.offered(LiveFlags.isOn) do
		all[id] = true
	end
	local park = LiveFlags.isOn(BuildLineRules.PARK_FLAG)
	local tidy = LiveFlags.isOn(SpaLayout.TIDY_FLAG)
	local want = CatalogueRules.placements(all, function(id: string): boolean
		return BuildRules.shown(id, LiveFlags.isOn)
	end, function(station: string): boolean
		return not SpaLayout.tidyHides(station, tidy)
	end, function(id: string): boolean
		return BuildLineRules.hidden(id, park) or CatalogueRules.plainHides(id, true) -- the looks are on the walls
	end, SpaLayout.counterWall())
	if WaitWindowRules.on(SpaLayout.inside(), LiveFlags.isOn) then
		want = WaitWindowRules.withSeats(want, FinaleShowRules.HELPERS)
	end
	for _, entry in want do
		local spot = spa:FindFirstChild(entry.spot, true)
		local at: CFrame? = if entry.spot == "SpotTub"
			then SpaLayout.slotTubSpot(slot)
			elseif spot and spot:IsA("Attachment") then (spot :: Attachment).WorldCFrame
			elseif SpaLayout.plotSpot(entry.spot) ~= nil then SpaLayout.slotSpot(
				entry.spot,
				slot
			)
			else nil
		local model = if at
			then stand(CatalogueRules.modelFor(entry.model, SpaLayout.inside()), at, spa)
			else nil
		if model then
			model.Name = entry.key -- CounterLook knows a counter build by it
			if entry.spot == "SpotDoorSign" then
				model:SetAttribute(FinaleShowRules.WAVE, FinaleShowRules.SIGN_WAVE)
			end
			for index, kind in FinaleShowRules.WINDOW_CATS do
				local seat = model:FindFirstChild(`Seat{index}`, true)
				if seat and seat:IsA("Attachment") then
					local on = (seat :: Attachment).WorldCFrame
					stand(`CleanACat_Cat_{kind}_Sit`, on, spa, CounterRules.CAT_SCALE)
				end
			end
		end
	end
end

-- The helpers at their stands, the customers at the counter and a cat with each of them.
local function cast(spa: Model, slot: number)
	local tubAt = SpaLayout.slotTubSpot(slot)
	local tub = stand(FinaleShowRules.TUB, tubAt, spa)
	if tub then
		stand(`CleanACat_Cat_{FinaleShowRules.TUB_CAT}_Sit`, seatOf(tub) or tubAt, spa)
	end
	stand(FinaleShowRules.DOOR, SpaLayout.slotSpot(ExpansionRules.SPOT, slot), spa)
	for index, id in WorkerRules.IDS do
		local worker = WorkerRules.WORKERS[id]
		local at = SpaLayout.slotSpot(worker.spot, slot)
		local station = stand(worker.stand, at, spa)
		if station == nil then
			continue
		end
		local seat = seatOf(station) or at
		local scale = station:GetAttribute("CatScale")
		stand(
			`CleanACat_Cat_{FinaleShowRules.STAND_CATS[index]}_Sit`,
			seat,
			spa,
			if type(scale) == "number" then scale else nil
		)
		local feet = station:FindFirstChild("WorkerSpot", true)
		if feet and feet:IsA("Attachment") then
			local from = (feet :: Attachment).WorldPosition
			local to = Vector3.new(seat.X, from.Y, seat.Z)
			stand(`CleanACat_NPC_Staff_{id}`, CFrame.lookAt(from, to), spa)
		end
	end
	local floor = spa:GetAttribute("FloorHeight")
	local up = if type(floor) == "number" then floor else 0
	for _, cat in FinaleShowRules.FLOOR do
		local at = CFrame.new(cat.x, up, cat.z) * CFrame.Angles(0, math.rad(cat.yaw), 0)
		local model = stand(cat.model, spa.WorldPivot * at, spa, FinaleShowRules.FLOOR_SCALE)
		if model then
			model:SetAttribute(FinaleShowRules.HOP, true)
		end
	end
	for _, guest in FinaleShowRules.GUESTS do
		local at = SpaLayout.counterSpot(CounterRules.SPOT_PREFIX, guest.place, slot)
		local on = SpaLayout.counterSpot(CounterRules.CAT_SPOT_PREFIX, guest.place, slot)
		if at and on then
			stand(`CleanACat_NPC_Customer_{guest.who}`, at, spa)
			local cat = stand(`CleanACat_Cat_{guest.cat}`, on, spa, CounterRules.CAT_SCALE)
			if cat then
				cat:SetAttribute(FinaleShowRules.HOP, true)
			end
		end
	end
end

local function ground(spa: Model)
	local winter = Workspace:GetAttribute(SpaLayout.WINTER_ON_ATTRIBUTE) == true
	for _, slab in FinaleShowRules.GROUND do
		local part = Instance.new("Part")
		part.Name = "FinaleGround"
		part.Size = slab.size
		part.CFrame = spa.WorldPivot * CFrame.new(slab.at)
		part.Color = if winter then slab.winter else slab.color
		part.Material = Enum.Material.SmoothPlastic
		part.CastShadow = false
		part.Parent = spa
	end
end

-- Puts the looks on, as PassWearService does in a real plot. Each painted part keeps its plain colour in the attribute
-- WAS, so the scene can start plain and paint the spa as it goes up.
local function looks(spa: Model, slot: number)
	local plain: { [BasePart]: Color3 } = {}
	local wall: Color3? = nil -- the outside walls' plain colour
	if LiveFlags.isOn(SolidWallRules.FLAG) then
		SpaPlain.paint(spa)
	end
	for _, part in spa:GetDescendants() do
		if part:IsA("BasePart") then
			plain[part :: BasePart] = (part :: BasePart).Color
			if string.match(part.Name, "_Wall$") then
				wall = wall or (part :: BasePart).Color
			end
		end
	end
	SpaPlain.forget(spa)
	local themes: { Model } = {}
	local floor = spa:GetAttribute("FloorHeight")
	local spot = SpaLayout.slotSpot(PassWearRules.THEME_SPOT, slot)
	for _, item in FinaleShowRules.LOOKS do
		local name = PassWearRules.asset(PassWearRules.THEME, item)
		local at = spot * CFrame.new(0, if type(floor) == "number" then -floor else 0, 0)
		local theme = if name then stand(name, at, spa) else nil
		if theme then
			SpaOutside.dress(spa, theme, item, true, true)
			SpaInside.dress(spa, theme, item, false)
			CounterLook.dress(spa, theme, item)
			table.insert(themes, theme)
		end
	end
	-- the dressers remember what they painted to give it back: they are told to let go, and the paint stays
	local painted: { [BasePart]: Color3 } = {}
	for part, was in plain do
		if part.Color ~= was then
			painted[part] = part.Color
			part:SetAttribute(FinaleShowRules.WAS, was)
		end
	end
	for _, theme in themes do
		-- the outside walls' colour is a skin of its own: plain too until the paint comes
		local skins = theme:FindFirstChild(ThemeOutsideRules.SKINS)
		if skins and wall then
			for _, skin in skins:GetChildren() do
				skin:SetAttribute(FinaleShowRules.WAS, wall)
			end
		end
		for _, child in theme:GetChildren() do
			child.Parent = spa
		end
		SpaOutside.undress(theme)
		SpaInside.undress(theme)
		CounterLook.undress(theme)
		theme:Destroy()
	end
	for part, colour in painted do
		part.Color = colour
	end
end

-- The dream spa for the plot in `slot`, placed at the stage but in no parent, with how many parts it has; nil when the plot is not there.
function FinaleShowService.make(slot: number): (Model?, number)
	local plot = SpaLayout.plotModel(slot)
	if plot == nil then
		return nil, 0
	end
	local spa = shell(plot, slot)
	builds(spa, slot)
	cast(spa, slot)
	looks(spa, slot)
	ground(spa)
	local parts = 0
	for _, item in spa:GetDescendants() do
		for _, class in STRIPPED do
			if item:IsA(class) then
				item:Destroy()
				break
			end
		end
		if item:IsA("BasePart") then
			local part = item :: BasePart
			if part.Transparency >= 1 and #part:GetChildren() == 0 then
				part:Destroy() -- a barrier or a touch pad: nothing to see
				continue
			end
			parts += 1
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
		elseif item:IsA("Attachment") and #item:GetChildren() == 0 then
			item:Destroy()
		end
	end
	for _, item in spa:GetDescendants() do
		for _, tag in item:GetTags() do
			item:RemoveTag(tag)
		end
	end
	spa:PivotTo(FinaleShowRules.stage())
	return spa, parts
end

local function clear(player: Player)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local old = if gui then gui:FindFirstChild(FinaleShowRules.GUI) else nil
	if old then
		old:Destroy()
	end
end

-- Hands `player` the dream spa while their final scene is due, and takes it back some time after it began.
local function follow(player: Player)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local slot = SpaLayout.slotOf(player)
	local due = player:GetAttribute(QuestFinaleRules.ATTRIBUTE) == true
	if not due then
		task.delay(FinaleShowRules.KEEP, function()
			if player.Parent and player:GetAttribute(QuestFinaleRules.ATTRIBUTE) ~= true then
				clear(player)
			end
		end)
		return
	end
	if
		gui == nil
		or slot == nil
		or gui:FindFirstChild(FinaleShowRules.GUI)
		or not LiveFlags.isOn(FinaleShowRules.FLAG)
	then
		return
	end
	local spa, parts = FinaleShowService.make(slot)
	if spa == nil then
		return
	end
	local holder = Instance.new("ScreenGui")
	holder.Name = FinaleShowRules.GUI
	holder.Enabled = false
	holder.ResetOnSpawn = false
	holder:SetAttribute(FinaleShowRules.PARTS, parts)
	spa.Parent = holder
	holder.Parent = gui
end

function FinaleShowService.Init(_services: { [string]: any }) end

function FinaleShowService.Start()
	local function watch(player: Player)
		if player:WaitForChild("PlayerGui", 30) == nil then
			return
		end
		local function safely()
			xpcall(follow, function(err: unknown)
				warn(`[FinaleShowService] {err}`)
			end, player)
		end
		player:GetAttributeChangedSignal(QuestFinaleRules.ATTRIBUTE):Connect(safely)
		player:GetAttributeChangedSignal(SpaLayout.SLOT_ATTRIBUTE):Connect(function()
			if player:GetAttribute(QuestFinaleRules.ATTRIBUTE) then
				safely() -- due since the join, before they had a plot
			end
		end)
		if player:GetAttribute(QuestFinaleRules.ATTRIBUTE) then
			safely()
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
end

return FinaleShowService
