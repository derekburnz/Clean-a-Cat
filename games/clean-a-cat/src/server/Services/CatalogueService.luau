--!strict
-- CatalogueService: stands the Build catalogue's built pieces in each player's plot (switch buildCatalogue, claim issue
-- 1374; CatalogueRules). Every CHECK_SECONDS it compares what a player's save has built with what stands in a
-- CleanACat_Catalogue folder inside their plot model, and adds or takes away the difference: a Counter tier built
-- swaps the old tier for the new one, and the switch going off clears every folder. Each piece is Model-Agent's
-- CleanACat_Build_ model (assets/clean-a-cat/blender/builds.py), found in Assets or in the catStash stash
-- (AssetStashService.find), pivoted onto the plot's spot Attachment of the same name. A plot model without that
-- spot (the small plot) gets nothing rather than a piece in the wrong place. Pieces are scenery: anchored, and no
-- collisions, touches or ray hits, so they never block a walk or a tap. The perks themselves are read by SpaService
-- through BuildRules.cataloguePerks. No remote.
--
-- API: none; it runs on its own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local AssetStashService = require(script.Parent:WaitForChild("AssetStashService"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local CHECK_SECONDS = 2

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
	local model = asset:Clone()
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
	local slot = SpaLayout.slotOf(player)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if save == nil or plot == nil then
		clear(player)
		return
	end
	local want = CatalogueRules.placements(save.stations, function(id: string): boolean
		return BuildRules.shown(id, LiveFlags.isOn)
	end)
	local folder = folders[player]
	if folder and folder.Parent ~= plot then
		clear(player) -- the player moved plot, or the plot was rebuilt
		folder = nil
	end
	if #want == 0 and folder == nil then
		return
	end
	if folder == nil then
		local made = Instance.new("Folder")
		made.Name = CatalogueRules.FOLDER
		made.Parent = plot
		folders[player] = made
		folder = made
	end
	local inFolder = folder :: Folder
	local keep: { [string]: boolean } = {}
	for _, entry in want do
		keep[entry.key] = true
		if inFolder:FindFirstChild(entry.key) then
			continue
		end
		local spot = plot:FindFirstChild(entry.spot, true)
		if spot == nil or not spot:IsA("Attachment") then
			continue -- this plot has no such spot
		end
		local asset = AssetStashService.find(entry.model)
		if asset == nil or not asset:IsA("Model") then
			missing(entry.model)
			continue
		end
		place(asset :: Model, (spot :: Attachment).WorldCFrame, entry.key).Parent = inFolder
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
				local ok, err = pcall(refresh, player)
				if not ok then
					warn(`[CatalogueService] {err}`)
				end
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return CatalogueService
