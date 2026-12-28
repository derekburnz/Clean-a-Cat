--!strict
-- SignDecorService: works out the trims on each player's spa name sign (SignDecorRules, issue 2580) from their save
-- and sets the Player attribute SignDecorRules.ATTRIBUTE, which every client's SignDecorController draws on that
-- player's gate sign. Nothing is sent by the client: there is no remote, and the list comes only from the save.
--   * the Spa Sign upgrade tier from the save's finished stations;
--   * the Winter Bells looks the save owns (bellsItems), while they count as owned (christmasEvent on, or
--     collectionBonus or cosmeticCrates on, as PassWearService's view).
-- Sent again on load, whenever the plot is drawn again (a build finished: StationService.onDrawn), when the
-- collection count changes (a look bought or given), on the switches, and every SWEEP seconds as a backstop.
-- Behind the LiveFlags switch signDecor: off clears the attribute, so every sign is plain.
-- (issue 2611) The player turns an owned trim on or off from Looks > Spa looks (REMOTE: an id and on or off); the
-- server checks the save owns it and keeps the trims turned off in the save's catPass.wear (SignDecorRules.set).
-- OWNED_ATTRIBUTE lists every owned trim, on or off, for the Looks window's tiles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local CosmeticCrateRules = require(Shared:WaitForChild("CosmeticCrateRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SignDecorRules = require(Shared:WaitForChild("SignDecorRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local SignDecorService = {}

local SWEEP = 15 -- seconds between backstop sweeps; a look bought shows by then even with no other signal

local watched: { [Player]: RBXScriptConnection } = {}

-- Every trim the save owns, or nil with the switch off or no save loaded.
local function ownedOf(player: Player): { string }?
	if not LiveFlags.isOn(SignDecorRules.FLAG) then
		return nil
	end
	local save = DataService.get(player)
	if save == nil then
		return nil
	end
	local data = save :: any
	local looks: { string } = {}
	if
		LiveFlags.isOn(ChristmasRules.FLAG)
		or LiveFlags.isOn(CollectionRules.FLAG)
		or CosmeticCrateRules.on()
	then
		looks = ChristmasRules.cleanOwned(data.bellsItems)
	end
	return SignDecorRules.decor(data.stations, looks)
end

local function show(player: Player, attribute: string, value: string?)
	if player:GetAttribute(attribute) ~= value then
		player:SetAttribute(attribute, value)
	end
end

local function refresh(player: Player)
	if player.Parent == nil then
		return
	end
	local owned = ownedOf(player)
	local save = DataService.get(player)
	if owned == nil or save == nil then
		show(player, SignDecorRules.ATTRIBUTE, nil)
		show(player, SignDecorRules.OWNED_ATTRIBUTE, nil)
		return
	end
	local off = SignDecorRules.offOf(CatPassRules.clean((save :: any).catPass).wear)
	show(player, SignDecorRules.ATTRIBUTE, SignDecorRules.encode(SignDecorRules.shown(owned, off)))
	show(player, SignDecorRules.OWNED_ATTRIBUTE, SignDecorRules.encode(owned))
end

-- (issue 2611) A tap on a trim's tile: on or off, only for a trim the save owns; kept in the save's catPass.wear.
local function onToggle(player: Player, rawId: unknown, rawOn: unknown, ...: unknown)
	if select("#", ...) > 0 or not LiveFlags.isOn(CatPassRules.FLAG) then
		return
	end
	local id = Guard.oneOf(rawId, SignDecorRules.IDS)
	local save = DataService.get(player)
	local owned = ownedOf(player)
	if id == nil or type(rawOn) ~= "boolean" or save == nil or owned == nil then
		return
	end
	local data = save :: any
	local pass = CatPassRules.clean(data.catPass)
	if not SignDecorRules.set(pass.wear, owned, id, rawOn :: boolean) then
		return -- not owned, or no change
	end
	data.catPass = pass
	refresh(player)
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

local function watch(player: Player)
	local existing: RBXScriptConnection? = watched[player]
	if existing == nil then
		watched[player] = player
			:GetAttributeChangedSignal(CollectionRules.COUNT_ATTRIBUTE)
			:Connect(function()
				refresh(player)
			end)
	end
end

function SignDecorService.Init(_services: { [string]: any }) end

function SignDecorService.Start()
	NetService.on(SignDecorRules.REMOTE, { perSecond = 2, burst = 4 }, onToggle)
	DataService.onLoaded:Connect(function(player: Player)
		watch(player)
		refresh(player)
	end)
	StationService.onDrawn(function(player: Player, _folder: Folder)
		refresh(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local connection: RBXScriptConnection? = watched[player]
		watched[player] = nil
		if connection then
			connection:Disconnect()
		end
	end)
	for _, flag in
		{
			SignDecorRules.FLAG,
			ChristmasRules.FLAG,
			CollectionRules.FLAG,
			CosmeticCrateRules.FLAG,
			CatPassRules.FLAG,
		}
	do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	refreshAll()
	task.spawn(function()
		while true do
			task.wait(SWEEP)
			refreshAll()
		end
	end)
end

return SignDecorService
