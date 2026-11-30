--!strict
-- AssetStashService: keeps the 20 moreCats cats' models and the Build pieces in ServerStorage until something needs
-- them, so a client does not download and hold them for nothing (switch catStash, issue 1329; AssetStashRules). With
-- the switch on, at start the server moves every stash group not yet needed out of ReplicatedStorage.Assets. A group
-- goes back into Assets, for good, the moment anything needs it:
--   - a cat rolled for the line, the hotel or a visit (CatRules.onRolled, told by CatRules.roll),
--   - a cat kind anywhere in a save as it loads (the line, the counter, the hotel, the Index),
--   - a model the server looks up by name (FigureService's asset, AssetStashService.need),
--   - a Build piece placed (BuildService calls need with its name).
-- Moving it back before the cat's kind is sent anywhere means each client has the models first: instances replicate
-- in order. Turning the switch off puts every model back within CHECK_SECONDS. No remote.
--
-- API
--   AssetStashService.need(name)   brings a cat kind's models, or one model by its name, back into Assets
--   AssetStashService.find(name) -> Instance?   a model by name in Assets or the stash, for the server only
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetStashRules = require(Shared:WaitForChild("AssetStashRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local CHECK_SECONDS = 10 -- how often the switch is read
local READ_WAIT = 15 -- seconds to wait for the switches' first read at start
local SCAN_DEPTH = 6 -- how deep a save is searched for cat kinds

local AssetStashService = {}

local held: { [string]: { Instance } } = {} -- group -> its models now in the stash
local needed: { [string]: boolean } = {} -- groups something has needed: never stashed again
local stashOn = false
local stashFolder: Folder? = nil

local function assetsFolder(): Instance?
	return ReplicatedStorage:FindFirstChild("Assets")
end

local function release(group: string)
	needed[group] = true
	local models = held[group]
	local assets = assetsFolder()
	if models == nil or assets == nil then
		return
	end
	held[group] = nil
	for _, model in models do
		model.Parent = assets
	end
end

function AssetStashService.need(name: string)
	local group = AssetStashRules.groupOf(name)
		or (if AssetStashRules.isCatKind(name) then name else nil)
	if group then
		release(group)
	end
end

function AssetStashService.find(name: string): Instance?
	local assets = assetsFolder()
	local found = if assets then assets:FindFirstChild(name) else nil
	if found == nil and stashFolder then
		found = (stashFolder :: Folder):FindFirstChild(name)
	end
	return found
end

-- Every cat kind in a save's keys and values, brought back.
local function scan(value: unknown, depth: number)
	if type(value) == "string" then
		if AssetStashRules.isCatKind(value) then
			release(value)
		end
	elseif type(value) == "table" and depth > 0 then
		for key, inner in value :: { [unknown]: unknown } do
			scan(key, depth - 1)
			scan(inner, depth - 1)
		end
	end
end

local function stashAll()
	local assets = assetsFolder()
	if assets == nil then
		return
	end
	local folder = stashFolder
	if folder == nil then
		local made = Instance.new("Folder")
		made.Name = AssetStashRules.FOLDER
		made.Parent = ServerStorage
		stashFolder = made
		folder = made
	end
	-- the saves already loaded first, so nobody in the server loses a cat they have
	for _, player in game:GetService("Players"):GetPlayers() do
		scan(DataService.get(player), SCAN_DEPTH)
	end
	for _, child in assets:GetChildren() do
		local group = AssetStashRules.groupOf(child.Name)
		if group and not needed[group] then
			local list = held[group]
			if list == nil then
				list = {}
				held[group] = list
			end
			table.insert(list :: { Instance }, child)
			child.Parent = folder
		end
	end
	assets:SetAttribute(AssetStashRules.ATTRIBUTE, true)
	stashOn = true
end

local function unstashAll()
	for group in held do
		release(group)
	end
	local assets = assetsFolder()
	if assets then
		assets:SetAttribute(AssetStashRules.ATTRIBUTE, nil)
	end
	stashOn = false
end

function AssetStashService.Init(_services: { [string]: any })
	CatRules.onRolled(AssetStashService.need)
end

function AssetStashService.Start()
	DataService.onLoaded:Connect(function(_player: Player, save: unknown)
		scan(save, SCAN_DEPTH)
	end)
	LiveFlags.waitForRead(READ_WAIT)
	while true do
		local on = LiveFlags.isOn(AssetStashRules.FLAG)
		if on and not stashOn then
			stashAll()
		elseif stashOn and not on then
			unstashAll()
		end
		task.wait(CHECK_SECONDS)
	end
end

return AssetStashService
