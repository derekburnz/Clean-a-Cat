--!strict
-- TubLookService: keeps each player's tub look on the Player (switch tubLook, issue 1864; TubLookRules has the
-- rule). The station tubs are drawn by StationService from the save; the wash tub is built by the player's own
-- client (ScrubController), which reads TubLookRules.ATTRIBUTE to build the same material. The attribute is set
-- from the save when it loads and each time the plot is drawn again (a build finished, a switch changed), and is
-- nil while the switch is off, so the client builds the plain tub. No remote, nothing saved: the look is read from
-- the Tub look builds the save already holds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local TubLookRules = require(Shared:WaitForChild("TubLookRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local TubLookService = {}

local function refresh(player: Player)
	local save = DataService.get(player)
	local look: string? = nil
	if save and LiveFlags.isOn(TubLookRules.FLAG) then
		look = TubLookRules.look(save.stations)
	end
	if player:GetAttribute(TubLookRules.ATTRIBUTE) ~= look then
		player:SetAttribute(TubLookRules.ATTRIBUTE, look)
	end
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

function TubLookService.Init(_services: { [string]: any }) end

function TubLookService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		refresh(player)
	end)
	-- the plot drawn again: a Tub look step was built, or a save was reset
	StationService.onDrawn(function(player: Player, _folder: Folder)
		refresh(player)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. TubLookRules.FLAG)
		:Connect(refreshAll)
	refreshAll()
end

return TubLookService
