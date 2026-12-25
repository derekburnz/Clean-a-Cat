--!strict
-- AssetStashService: keeps models in ServerStorage until something needs them, so a client does not download and hold
-- them for nothing (switch catStash, issue 1329; AssetStashRules says which): the later cats, the Build pieces and,
-- with stashMore (issue 4354), the first special cats and every model only the server clones. The models leave
-- ReplicatedStorage.Assets as the server starts, before its first player can be sent them, and come back if the
-- switches' first read says so. A group goes back into Assets the moment anything needs it:
--   - a cat rolled for the line, the hotel or a visit (CatRules.onRolled, told by CatRules.roll),
--   - a cat kind anywhere in a save as it loads (the line, the counter, the hotel; the Index while stashMore is off),
--   - a model the server looks up by name (FigureService's asset, AssetStashService.need),
--   - a Build piece placed (BuildService calls need with its name).
-- Moving it back before the cat's kind is sent anywhere means each client has the models first: instances replicate
-- in order. A Build piece stays for good. A cat stays while anyone has it and, with stashBack (issue 4355), goes back
-- to the stash AssetStashRules.BACK_AFTER seconds after the last of them. Models only the server clones never go back:
-- their services ask `find`. Turning a switch off puts its models back within CHECK_SECONDS. No remote.
--
-- API
--   AssetStashService.need(name)   brings a cat kind's models, or one model by its name, back into Assets
--   AssetStashService.find(name) -> Instance?   a model by name in Assets or the stash, for the server only
--   AssetStashService.inPlay(list) `list()` returns a service's own tables that name the cats it has out
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetStashRules = require(Shared:WaitForChild("AssetStashRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local CHECK_SECONDS = 10 -- how often the switches are read
local READ_WAIT = 15 -- seconds to wait for the switches' first read at start
local BACK_SECONDS = 60 -- (stashBack) how often idle cats are looked for
local BACK_AT_ONCE = 3 -- (stashBack) cats put back in one look, so no client drops a pile of models in one frame

local AssetStashService = {}

local held: { [string]: { Instance } } = {} -- group -> its models now in the stash
local used: { [string]: number } = {} -- group -> os.clock() when something last needed it; one named here is in Assets
local lists: { () -> unknown } = {} -- each service's cats in play
local stashFolder: Folder? = nil

local function assetsFolder(): Instance?
	return ReplicatedStorage:FindFirstChild("Assets")
end

-- Puts a group's stashed models back into Assets.
local function bring(group: string)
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

local function release(group: string)
	used[group] = os.clock()
	bring(group)
end

function AssetStashService.need(name: string)
	local group = AssetStashRules.groupOf(name)
		or (if AssetStashRules.isCatKind(name) then name else nil)
	if group and not AssetStashRules.isServerOnly(group) then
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

function AssetStashService.inPlay(list: () -> unknown)
	table.insert(lists, list)
end

-- Every cat kind in a save, or in a service's own tables, brought back or kept out.
local function scan(value: unknown)
	local found: { [string]: boolean } = {}
	-- before the switches' first read stashMore reads as off: the Index waits, and Start scans again after the read
	local more = LiveFlags.isOn(AssetStashRules.MORE_FLAG) or not LiveFlags.read()
	AssetStashRules.kindsIn(value, more, found)
	for kind in found do
		release(kind)
	end
end

-- Every cat anyone in the server has: in the loaded saves and in the services' own tables.
local function scanAll()
	for _, player in game:GetService("Players"):GetPlayers() do
		scan(DataService.get(player))
	end
	for _, list in lists do
		scan(list())
	end
end

-- Moves every model of Assets whose group `wanted` says to keep back into the stash, but none in use.
local function stash(wanted: (group: string) -> boolean)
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
	for _, child in assets:GetChildren() do
		local group = AssetStashRules.groupOf(child.Name)
		if group and used[group] == nil and wanted(group) then
			local list = held[group]
			if list == nil then
				list = {}
				held[group] = list
			end
			table.insert(list :: { Instance }, child)
			child.Parent = folder
		end
	end
end

local function mark(on: boolean)
	local assets = assetsFolder()
	if assets then
		assets:SetAttribute(AssetStashRules.ATTRIBUTE, if on then true else nil)
	end
end

-- Brings the stash in line with the switches.
local function follow()
	local function wanted(group: string): boolean
		return AssetStashRules.isOn(group, LiveFlags.isOn)
	end
	local back: { string } = {}
	for group in held do
		if not wanted(group) then
			table.insert(back, group)
		end
	end
	for _, group in back do
		bring(group)
	end
	stash(wanted)
	mark(LiveFlags.isOn(AssetStashRules.FLAG))
end

-- (stashBack) The cats nobody has had for a while go back to the stash.
local function putBack()
	scanAll()
	local idle = AssetStashRules.idle(used, os.clock(), BACK_AT_ONCE)
	if #idle == 0 then
		return
	end
	local going: { [string]: boolean } = {}
	for _, kind in idle do
		used[kind] = nil
		going[kind] = true
	end
	stash(function(group: string): boolean
		return going[group] == true and AssetStashRules.isOn(group, LiveFlags.isOn)
	end)
end

function AssetStashService.Init(_services: { [string]: any })
	CatRules.onRolled(AssetStashService.need)
	-- before the first player can be sent them: with a switch off, its models come back at the first read
	stash(function(): boolean
		return true
	end)
	mark(true)
end

function AssetStashService.Start()
	DataService.onLoaded:Connect(function(_player: Player, save: unknown)
		scan(save)
	end)
	scanAll()
	LiveFlags.waitForRead(READ_WAIT)
	local state: string? = nil
	local nextLook = os.clock() + BACK_SECONDS
	while true do
		local on = LiveFlags.isOn(AssetStashRules.FLAG)
		local now = `{on}|{LiveFlags.isOn(AssetStashRules.MORE_FLAG)}`
		if now ~= state then
			state = now
			scanAll() -- nobody in the server loses a cat they have
			follow()
		end
		if on and LiveFlags.isOn(AssetStashRules.BACK_FLAG) and os.clock() >= nextLook then
			nextLook = os.clock() + BACK_SECONDS
			putBack()
		end
		task.wait(CHECK_SECONDS)
	end
end

return AssetStashService
