--!strict
-- SignDecorService: works out the trims on each player's spa name sign (SignDecorRules, issue 2580) from their save
-- and sets the Player attribute SignDecorRules.ATTRIBUTE, which every client's SignDecorController draws on that
-- player's gate sign. Nothing is sent by the client: there is no remote, and the list comes only from the save.
--   * the Spa Sign upgrade tier from the save's finished stations;
--   * the Winter Bells looks the save owns (bellsItems), while they count as owned (christmasEvent on, or
--     collectionBonus on, as PassWearService's view).
-- Sent again on load, whenever the plot is drawn again (a build finished: StationService.onDrawn), when the
-- collection count changes (a look bought or given), on the switches, and every SWEEP seconds as a backstop.
-- Behind the LiveFlags switch signDecor: off clears the attribute, so every sign is plain.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChristmasRules = require(Shared:WaitForChild("ChristmasRules"))
local CollectionRules = require(Shared:WaitForChild("CollectionRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SignDecorRules = require(Shared:WaitForChild("SignDecorRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local SignDecorService = {}

local SWEEP = 15 -- seconds between backstop sweeps; a look bought shows by then even with no other signal

local watched: { [Player]: RBXScriptConnection } = {}

local function valueFor(player: Player): string?
	if not LiveFlags.isOn(SignDecorRules.FLAG) then
		return nil
	end
	local save = DataService.get(player)
	if save == nil then
		return nil
	end
	local data = save :: any
	local looks: { string } = {}
	if LiveFlags.isOn(ChristmasRules.FLAG) or LiveFlags.isOn(CollectionRules.FLAG) then
		looks = ChristmasRules.cleanOwned(data.bellsItems)
	end
	return SignDecorRules.encode(SignDecorRules.decor(data.stations, looks))
end

local function refresh(player: Player)
	if player.Parent == nil then
		return
	end
	local value = valueFor(player)
	if player:GetAttribute(SignDecorRules.ATTRIBUTE) ~= value then
		player:SetAttribute(SignDecorRules.ATTRIBUTE, value)
	end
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
	for _, flag in { SignDecorRules.FLAG, ChristmasRules.FLAG, CollectionRules.FLAG } do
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
