--!strict
-- RareShoutController: shows the gold banner when someone on any server gets a Legendary (issue 2057, switch
-- rareShout, RareShoutService). The server's RareShout (who, what, sort) is checked again here and becomes a notice
-- card (UI.toast) with the pet's or cat's portrait; the card is gold and shows 4 s (ToastRules). Nothing shows while
-- the switch is off or the player turned "Rare finds" off on the Settings card (or, with saveSettings, turned it off on
-- an earlier visit: SettingsController.onLoaded). No remotes are fired.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RareShoutRules = require(Shared:WaitForChild("RareShoutRules"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SettingsRules = require(Shared:WaitForChild("SettingsRules"))

local UI = require(script.Parent.Parent:WaitForChild("UI"))

local RareShoutController = {}

local wanted = true -- the Settings card's Rare finds

local function noDecode(_text: string): unknown
	error("no JSON here")
end

function RareShoutController.Init(controllers: { [string]: any })
	-- (saveSettings, issue 2316) the saved Rare finds choice, applied on join
	controllers.SettingsController.onLoaded(function(settings: SettingsRules.Settings)
		wanted = settings.rareShouts ~= false
	end)
end

function RareShoutController.Start()
	UI.onSettingsChanged(function(settings: SettingsRules.Settings)
		wanted = settings.rareShouts ~= false
	end)
	Remotes.event("RareShout").OnClientEvent
		:Connect(function(who: unknown, what: unknown, sort: unknown)
			if not wanted or not LiveFlags.isOn(RareShoutRules.FLAG) then
				return
			end
			local shout = RareShoutRules.parse(
				{ kind = "rare", who = who, what = what, sort = sort, tag = "" },
				noDecode,
				CrateRules.rarityOf,
				CatRules.rarityOf
			)
			if shout then
				UI.toast(RareShoutRules.text(shout.who, shout.what, shout.sort), "info", shout.what)
			end
		end)
end

return RareShoutController
