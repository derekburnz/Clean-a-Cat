--!strict
-- PatternLookService: buys a pattern look with coins (PatternLookRules, switch patternLooks, issue 2997). The client
-- sends only a look id (REMOTE) from a tap on its locked tile in Looks > Spa decor; the server checks the switches,
-- the id, that the save does not own it yet and has the coins, then takes the coins, records the look in the save's
-- catPass.wear (PatternLookRules.give: no new save field) and has PassWearService put it on. A second buy of an owned
-- look is refused before any coins move. Looks only: no perk, no luck, nothing random. Needs passWear and catPass.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local PatternLookService = {}

local function on(): boolean
	return LiveFlags.isOn(PatternLookRules.FLAG)
		and LiveFlags.isOn(PassWearRules.FLAG)
		and LiveFlags.isOn(CatPassRules.FLAG)
end

local function onBuy(player: Player, rawId: unknown, ...: unknown)
	if select("#", ...) > 0 or not on() then
		return
	end
	local id = Guard.oneOf(rawId, PatternLookRules.IDS)
	local save = DataService.get(player)
	if id == nil or save == nil or not PatternLookRules.sold(id) then
		return
	end
	local look = PatternLookRules.get(id) :: PatternLookRules.Look
	local data = save :: any
	local pass = CatPassRules.clean(data.catPass)
	local why = PatternLookRules.canBuy(pass.wear, data.coins, id)
	if why ~= nil then
		NetService.notice(player, why, "warning")
		return
	end
	if not PatternLookRules.give(pass.wear, id) then
		return
	end
	data.coins -= look.price
	data.catPass = pass
	WalletService.show(player)
	Telemetry.economy(player, "coins", "sink", look.price, data.coins, "Shop", id)
	PassWearService.bought(player, id)
end

function PatternLookService.Init(_services: { [string]: any }) end

function PatternLookService.Start()
	NetService.on(PatternLookRules.REMOTE, { perSecond = 1, burst = 2 }, onBuy)
end

return PatternLookService
