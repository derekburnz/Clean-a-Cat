--!strict
-- CatalogueService: stands the Build catalogue's built pieces in each player's plot (switch buildCatalogue, claim issue
-- 1374; CatalogueRules). Every CHECK_SECONDS it compares what a player's save has built with what stands in a
-- CleanACat_Catalogue folder inside their plot model, and adds or takes away the difference: a Counter tier built
-- swaps the old tier for the new one, and the switch going off clears every folder. Each piece is Model-Agent's
-- CleanACat_Build_ model (assets/clean-a-cat/blender/builds.py), found in Assets or in the catStash stash
-- (AssetStashService.find), pivoted onto the plot's spot Attachment of the same name. A plot model without that
-- spot (the small plot) gets nothing rather than a piece in the wrong place. Pieces are scenery: anchored, and no
-- collisions, touches or ray hits, so they never block a walk or a tap. The perks themselves are read by SpaService
-- through BuildRules.cataloguePerks. It also keeps the Player attribute CatRules.RARER_ATTRIBUTE at the built Spa
-- Sign's share (switch doorSign), so the chance board, the Index and the line show the chances SpaService rolls, and
-- RINSE_ATTRIBUTE at the built Rinser's speed (switch rinser), which the hand rinse reads (ScrubController). A Rinser
-- stands on each built tub as the tub stands (SpotTub turned with spawnView), and follows it when it turns. No remote.
-- (switch petPerks, issue 1504) The pets beside the player add their share of rarer rolls to RARER_ATTRIBUTE, so every
-- shown chance stays the rolled one, and their hand speed goes out as the Player attribute PerkRules.SPEED_ATTRIBUTE.
-- (switch waitWindow, issue 2535) In the walk-in spa a WaitSeats model with a seat for the player and each hired
-- helper always stands, whatever is built (WaitWindowRules.withSeats); its tips still come only with the build.
--
-- API: none; it runs on its own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PerkRules = require(Shared:WaitForChild("PerkRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WaitWindowRules = require(Shared:WaitForChild("WaitWindowRules"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local PetService = require(script.Parent:WaitForChild("PetService"))

local CHECK_SECONDS = 2
local RINSE_ATTRIBUTE = "RinseSpeed" -- (switch rinser) ScrubController reads the same name

local CatalogueService = {}

local folders: { [Player]: Folder } = {}
local warned: { [string]: boolean } = {} -- model names already reported missing

local function missing(name: string)
	if not warned[name] then
		warned[name] = true
		warn(`[CatalogueService] {name} is not in Assets or the stash`)
	end
end

local function clear(player: Player)
	local folder = folders[player]
	folders[player] = nil
	if folder then
		folder:Destroy()
	end
end

-- A scenery copy of `asset` whose pivot sits on `at`.
local function place(asset: Model, at: CFrame, key: string): Model
	local model = asset:Clone() :: Model
	model.Name = key
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local base = part :: BasePart
			base.Anchored = true
			base.CanCollide = false
			base.CanTouch = false
			base.CanQuery = false
		end
	end
	model:PivotTo(at)
	return model
end

local function refresh(player: Player)
	local save = DataService.get(player)
	-- (switch doorSign) the Spa Sign's share of rarer rolls, for the board, the Index and the line; nil with none
	local perks = PetService.perks(player) -- (switch petPerks) all 0 with it off
	local rarer = (if save then BuildRules.catalogueRarer(save.stations, LiveFlags.isOn) else 0)
		+ perks.rarer
	local shown: number? = if rarer > 0 then rarer else nil
	if player:GetAttribute(CatRules.RARER_ATTRIBUTE) ~= shown then
		player:SetAttribute(CatRules.RARER_ATTRIBUTE, shown)
	end
	-- (switch rinser) the Rinser's share faster on the hand rinse; nil with none
	local speed = if save then BuildRules.catalogueSpeed(save.stations, LiveFlags.isOn) else 0
	local fast: number? = if speed > 0 then speed else nil
	if player:GetAttribute(RINSE_ATTRIBUTE) ~= fast then
		player:SetAttribute(RINSE_ATTRIBUTE, fast)
	end
	-- (switch petPerks) the pets' hand speed, for every hand wash step; nil with none
	local hand: number? = if perks.speed > 0 then perks.speed else nil
	if player:GetAttribute(PerkRules.SPEED_ATTRIBUTE) ~= hand then
		player:SetAttribute(PerkRules.SPEED_ATTRIBUTE, hand)
	end
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if save == nil or plot == nil or slot == nil then
		clear(player)
		return
	end
	local tidy = LiveFlags.isOn(SpaLayout.TIDY_FLAG)
	local park = LiveFlags.isOn(BuildLineRules.PARK_FLAG)
	-- (wallLooks, issue 2578) the paper is a look the player picks (PassWearService draws it), so the build draws none
	local plain = LiveFlags.isOn(CatalogueRules.PLAIN_FLAG)
		or LiveFlags.isOn(CatalogueRules.LOOKS_FLAG)
	local want = CatalogueRules.placements(save.stations, function(id: string): boolean
		return BuildRules.shown(id, LiveFlags.isOn)
	end, function(station: string): boolean
		return not SpaLayout.tidyHides(station, tidy) -- (issue 1933) no tub drawn there, so nothing of a tub's
	end, function(id: string): boolean
		return BuildLineRules.hidden(id, park) -- (buildPark, issue 1939) a parked build has no model
			or CatalogueRules.plainHides(id, plain) -- (plainWalls, issue 2573) the walls stay plain
	end, SpaLayout.counterWall()) -- (counterWall, issue 2579) the wall counter's own tiers
	-- (switch waitWindow, issue 2535) a seat for every cat washed at once: the player's and each hired helper's
	if
		WaitWindowRules.on(SpaLayout.inside(), LiveFlags.isOn)
		and LiveFlags.isOn(WaitWindowRules.SEATS_FLAG)
		and BuildRules.shown(`{WaitWindowRules.SEATS_PREFIX}1`, LiveFlags.isOn)
	then
		local helpers = 0
		if LiveFlags.isOn(WorkerRules.FLAG) then
			for _, id in WorkerRules.IDS do
				if save.workers[id] ~= nil then
					helpers += 1
				end
			end
		end
		want = WaitWindowRules.withSeats(want, helpers)
	end
	local folder: Folder? = folders[player]
	if folder and folder.Parent ~= plot then
		clear(player) -- the player moved plot, or the plot was rebuilt
		folder = nil
	end
	local inFolder: Folder
	if folder then
		inFolder = folder
	elseif #want == 0 then
		return
	else
		inFolder = Instance.new("Folder")
		inFolder.Name = CatalogueRules.FOLDER
		inFolder.Parent = plot
		folders[player] = inFolder
	end
	local keep: { [string]: boolean } = {}
	for _, entry in want do
		keep[entry.key] = true
		local spot = plot:FindFirstChild(entry.spot, true)
		local at: CFrame
		if spot ~= nil and spot:IsA("Attachment") then
			-- a tub's piece stands as the tub does: the first tub turns with spawnView (SpaLayout.slotTubSpot)
			at = if not entry.tub
				then (spot :: Attachment).WorldCFrame
				elseif entry.spot == "SpotTub" then SpaLayout.slotTubSpot(slot :: number)
				else SpaLayout.slotSpot(entry.spot, slot :: number)
		elseif SpaLayout.plotSpot(entry.spot) ~= nil then
			-- a spot the layout's tables hold and the plot model does not (SpotWaitSeats)
			at = SpaLayout.slotSpot(entry.spot, slot :: number)
		else
			continue -- this plot has no such spot
		end
		local standing = inFolder:FindFirstChild(entry.key)
		if standing then
			if
				entry.tub
				and standing:IsA("Model")
				and not (standing :: Model):GetPivot():FuzzyEq(at, 1e-3)
			then
				(standing :: Model):PivotTo(at) -- the tub turned
			end
			continue
		end
		local model = CatalogueRules.modelFor(entry.model, SpaLayout.inside()) -- (issue 2538) the walk-in room's own
		local asset = AssetStashService.find(model)
		if asset == nil or not asset:IsA("Model") then
			missing(model)
			continue
		end
		place(asset :: Model, at, entry.key).Parent = inFolder
	end
	for _, child in inFolder:GetChildren() do
		if not keep[child.Name] then
			child:Destroy()
		end
	end
end

function CatalogueService.Init(_services: { [string]: any }) end

function CatalogueService.Start()
	Players.PlayerRemoving:Connect(clear)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				xpcall(refresh, function(err: unknown)
					warn(`[CatalogueService] {err}`)
				end, player)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return CatalogueService
