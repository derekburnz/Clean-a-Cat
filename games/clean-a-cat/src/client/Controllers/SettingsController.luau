--!strict
-- SettingsController: applies the Settings card (UI/Settings, switch settingsCard, #230). The Music and Sounds sliders
-- set the SoundGroup levels through Audio; Less screen shake and Less sparkle go to UI/Comfort, so every screen and
-- effect that asks Comfort.reducedMotion() or Comfort.lessSparkle() calms down; the HUD size goes to UI/HudSize (issue
-- 2216). If the switch goes off, everything goes back to the defaults. (musicPlayer, issue 2514) The Songs row's
-- skip, pick and shuffle go to Audio, and Audio's song goes back to the row.
-- (switch saveSettings, issue 2316) The values are kept in the save: the server's PlayerSettings on join is applied
-- and drawn on the card unless the player already changed one this visit, and a change is sent with
-- RequestSaveSettings once the player stops for SettingsRules.SAVE_QUIET seconds (a slider being dragged sends once,
-- when it stops). The server checks every value. SettingsController.onLoaded(fn) tells others (RareShoutController)
-- about loaded values, since UI.showSettings fires no change.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SettingsRules = require(Shared:WaitForChild("SettingsRules"))

local Client = script.Parent.Parent
local Audio = require(Client:WaitForChild("Audio"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))
local Hints = require(Client:WaitForChild("UI"):WaitForChild("Hints"))
local HudSize = require(Client:WaitForChild("UI"):WaitForChild("HudSize"))
local UI = require(Client:WaitForChild("UI"))

local SettingsController = {}

local FLAG = "settingsCard"
local SAVE_FLAG = "saveSettings"

local changedByPlayer = false
local loadedApplied = false -- (saveSettings) the saved values were applied on join
local sent: SettingsRules.Settings? = nil -- the values last saved or loaded, so the same ones are not sent again
local sendToken = 0
local loadedListeners: { (SettingsRules.Settings) -> () } = {}

local function apply(settings: SettingsRules.Settings)
	Audio.applySettings({
		music = settings.music > 0,
		sound = settings.sounds > 0,
		musicLevel = settings.music,
		soundLevel = settings.sounds,
	})
	Comfort.setChoices(settings.lessShake, settings.lessSparkle)
	HudSize.set(settings.hudSize) -- (hudSize, issue 2216) reads as Normal while its switch is off
	Hints.set(settings.hints) -- (hintsToggle, issue 2777) changes nothing while its switch is off
end

-- (saveSettings) Sends `settings` to be saved once the player has stopped changing them for SAVE_QUIET seconds.
local function saveSoon(settings: SettingsRules.Settings)
	if not LiveFlags.isOn(SAVE_FLAG) then
		return
	end
	sendToken += 1
	local token = sendToken
	task.delay(SettingsRules.SAVE_QUIET, function()
		local last = sent
		if token ~= sendToken or (last ~= nil and SettingsRules.same(last, settings)) then
			return
		end
		sent = table.clone(settings)
		Remotes.event("RequestSaveSettings"):FireServer(settings)
	end)
end

-- (saveSettings) The saved values from the server, once on join.
local function onLoaded(raw: unknown)
	if changedByPlayer or not LiveFlags.isOn(FLAG) or not LiveFlags.isOn(SAVE_FLAG) then
		return
	end
	local settings = SettingsRules.clean(raw)
	sent = table.clone(settings)
	loadedApplied = true
	apply(settings)
	UI.showSettings(settings)
	for _, fn in loadedListeners do
		task.spawn(fn, table.clone(settings))
	end
end

function SettingsController.Init(_controllers: { [string]: any }) end

-- fn(settings) when the saved values arrive on join and are applied.
function SettingsController.onLoaded(fn: (SettingsRules.Settings) -> ())
	table.insert(loadedListeners, fn)
end

-- (musicPlayer, issue 2514) The Songs row: shows what Audio plays and hands its three buttons to Audio.
local MUSIC_FLAG = "musicPlayer"
local function startMusicPlayer()
	local SettingsCard = require(Client:WaitForChild("UI"):WaitForChild("Settings")) :: any
	local function show()
		SettingsCard.setMusic(if LiveFlags.isOn(MUSIC_FLAG) then Audio.music() else nil)
	end
	Audio.onMusicChanged(show)
	SettingsCard.onMusic(function(action: string, value: any)
		if not LiveFlags.isOn(MUSIC_FLAG) then
			return
		end
		if action == "skip" then
			Audio.skip()
		elseif action == "pick" and type(value) == "string" then
			Audio.pickTrack(value)
		elseif action == "shuffle" and type(value) == "boolean" then
			Audio.setShuffle(value)
		end
	end)
	local function follow()
		Audio.allowPlayer(LiveFlags.isOn(MUSIC_FLAG))
		show()
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. MUSIC_FLAG)
		:Connect(follow)
	follow()
end

-- (halfVolume, issue 2530) Until the player moves a slider or their saved values arrive, both sliders start at
-- SettingsRules.START_LEVEL while the switch is on (full while it is off). Run again when either switch changes.
local function freshStart()
	if not LiveFlags.isOn(FLAG) or changedByPlayer or loadedApplied then
		return
	end
	local start = SettingsRules.startDefaults(LiveFlags.isOn(SettingsRules.HALF_FLAG))
	apply(start)
	UI.showSettings(start)
end

function SettingsController.Start()
	startMusicPlayer()
	freshStart()
	ReplicatedStorage
		:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. SettingsRules.HALF_FLAG)
		:Connect(freshStart)
	UI.onSettingsChanged(function(settings: SettingsRules.Settings)
		if not LiveFlags.isOn(FLAG) then
			return
		end
		changedByPlayer = true
		apply(settings)
		saveSoon(settings)
	end)
	Remotes.event("PlayerSettings").OnClientEvent:Connect(onLoaded)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(function()
			if not LiveFlags.isOn(FLAG) and (changedByPlayer or loadedApplied) then
				changedByPlayer = false
				loadedApplied = false
				local defaults = SettingsRules.defaults()
				apply(defaults)
				UI.showSettings(defaults)
			end
			freshStart()
		end)
end

return SettingsController
