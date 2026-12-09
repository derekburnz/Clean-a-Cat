--!strict
-- SettingsService: keeps the Settings card's values from one visit to the next (issue 2316, switch saveSettings, with
-- settingsCard). They live in the save field `settings` (SaveSchema), read with SettingsRules.clean.
--   - On load, a save that holds settings gets them back with PlayerSettings, cleaned; SettingsController applies
--     them unless the player already changed one this visit.
--   - RequestSaveSettings(settings), 1 a second: the whole table is checked with SettingsRules.parse (exactly the
--     known keys, levels in 0..1, booleans, a HUD size of HUD_SIZES); anything else is refused and nothing is stored.
-- With either switch off nothing is sent or stored, and a stored field is left untouched for when it is on again.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SettingsRules = require(Shared:WaitForChild("SettingsRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))

local SettingsService = {}

SettingsService.FLAG = "saveSettings"
local CARD_FLAG = "settingsCard"

local function on(): boolean
	return LiveFlags.isOn(SettingsService.FLAG) and LiveFlags.isOn(CARD_FLAG)
end

local function onSave(player: Player, raw: unknown)
	if not on() then
		return
	end
	local settings = SettingsRules.parse(raw)
	local save = DataService.get(player)
	if settings == nil or save == nil then
		return
	end
	local stored = save.settings
	if stored ~= nil and SettingsRules.same(SettingsRules.clean(stored), settings) then
		return
	end
	save.settings = settings :: any
end

local function onLoaded(player: Player, save: SaveSchema.Save)
	local stored = save.settings
	if not on() or stored == nil then
		return
	end
	NetService.fire(player, "PlayerSettings", SettingsRules.clean(stored))
end

function SettingsService.Init(_services: { [string]: any }) end

function SettingsService.Start()
	NetService.on("RequestSaveSettings", { perSecond = 1, burst = 2 }, onSave)
	DataService.onLoaded:Connect(onLoaded)
end

return SettingsService
