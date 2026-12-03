--!strict
-- MetService: remembers in the save which wash steps and spa tasks the player has started (MetRules, switch
-- firstPointer, issue 1583), for the pointer that shows on the first meeting of each step. The client reports a step
-- with RequestStepMet as the player starts it; the set is mirrored to the Player attribute MetRules.ATTRIBUTE. Nothing
-- is paid or unlocked by it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local MetRules = require(Shared:WaitForChild("MetRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))

local CHECK_SECONDS = 1

local MetService = {}

-- The save's set; a save loaded by an older build's template has none yet.
local function metOf(save: any): { [string]: boolean }
	if type(save.met) ~= "table" then
		save.met = {}
	end
	return save.met
end

-- The attribute follows the save and the switch: the set's text with the switch on, nothing with it off or no save.
local function mirror(player: Player)
	local save = DataService.get(player)
	local text: string? = nil
	if save ~= nil and LiveFlags.isOn(MetRules.FLAG) then
		text = MetRules.text(metOf(save))
	end
	if player:GetAttribute(MetRules.ATTRIBUTE) ~= text then
		player:SetAttribute(MetRules.ATTRIBUTE, text)
	end
end

local function onMet(player: Player, rawId: unknown)
	if not LiveFlags.isOn(MetRules.FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	if MetRules.add(metOf(save), rawId) then
		mirror(player)
	end
end

function MetService.Init(_services: { [string]: any }) end

function MetService.Start()
	NetService.on("RequestStepMet", { perSecond = 2, burst = 6 }, onMet)
	task.spawn(function()
		while true do
			-- the save loads a moment after the player joins, and the switch can change: looked at each second
			for _, player in Players:GetPlayers() do
				mirror(player)
			end
			task.wait(CHECK_SECONDS)
		end
	end)
end

return MetService
