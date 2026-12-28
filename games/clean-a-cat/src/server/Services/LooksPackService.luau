--!strict
-- LooksPackService: the looks packs (issue 2361, LooksPackRules), sold behind the switch looksPacks, off by default.
--
--   RequestLooksPack (key)   opens Roblox's prompt for that pack's developer product (PurchaseService.prompt) while
--                            the switch is on, the save is loaded, the save does not hold the pack and
--                            LooksPackRules.PROMPT_SECONDS have passed since this player's last prompt. Nothing else
--                            opens it.
--
-- The grant (PurchaseService.register, one per pack) adds the pack's key to save.packs and keeps the Player attribute
-- LooksPackRules.ATTRIBUTE_PREFIX .. key = true, for the Shop card's "Yours". It is registered whatever the switch, so
-- a receipt Roblox sends after the switch went off is still granted and stored. The pack's looks are worn through
-- PassWearService (PassWearRules.withPacks): its first outfit and its spa look go on by themselves while nothing of
-- their kind is on, so the buy is seen at once. A receipt for a pack the save already holds is answered as granted
-- and changes nothing (the server never prompts for one, so it can only be a repeat).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local LooksPackRules = require(Shared:WaitForChild("LooksPackRules"))
local OwnerTestRules = require(Shared:WaitForChild("OwnerTestRules"))
local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PassWearService = require(script.Parent:WaitForChild("PassWearService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local LooksPackService = {}

local lastPrompt: { [Player]: number } = {}

local function on(): boolean
	return LiveFlags.isOn(LooksPackRules.FLAG)
end

-- The owned attributes from the save: true for each pack it holds, nil for the rest.
local function show(player: Player, save: SaveSchema.Save?)
	local owned = LooksPackRules.clean(if save then (save :: any).packs else nil)
	for _, key in LooksPackRules.KEYS do
		local value = if table.find(owned, key) then true else nil
		if player:GetAttribute(LooksPackRules.ATTRIBUTE_PREFIX .. key) ~= value then
			player:SetAttribute(LooksPackRules.ATTRIBUTE_PREFIX .. key, value)
		end
	end
end

-- Puts pack `key` in the save and on: true when it was not there yet. No yield, no words and no purchase counted: the
-- caller does those (the receipt's grant below, and BuilderGoneService's swap, issue 4735).
function LooksPackService.give(player: Player, save: SaveSchema.Save, key: string): boolean
	local entry = LooksPackRules.packOf(key)
	if entry == nil then
		return false
	end
	local data = save :: any
	local packs, isNew = LooksPackRules.add(data.packs, key, LiveFlags.isOn(SaveKeep.PAID_FLAG))
	data.packs = packs
	show(player, save)
	if not isNew then
		return false
	end
	-- the first outfit and the spa look go on while nothing of their kind is on, after the caller returns
	task.defer(function()
		if player.Parent ~= Players then
			return
		end
		local outfit = entry.outfits[1]
		if outfit then
			PassWearService.gotten(player, PassWearRules.OUTFIT, outfit)
		end
		local theme = entry.themes[1]
		if theme then
			PassWearService.gotten(player, PassWearRules.THEME, theme)
		end
		-- (accessoryPacks) and its face and back pieces, each in its own slot
		local accessories: { [string]: { string } } = { face = entry.faces, back = entry.backs }
		for kind, list in accessories do
			if list[1] then
				PassWearService.gotten(player, kind, list[1])
			end
		end
	end)
	return true
end

-- Checks before it changes anything and does not yield (PurchaseService.register).
local function grant(key: string)
	return function(player: Player, save: SaveSchema.Save, receipt: { [string]: any }): boolean
		local entry = LooksPackRules.packOf(key)
		if entry == nil then
			return false
		end
		if not LooksPackService.give(player, save, key) then
			return true -- a repeat: already given
		end
		Telemetry.event(player, "looks_pack", 1, { key })
		if not OwnerTestRules.isTest(tostring(receipt.PurchaseId)) then
			NetService.notice(player, `{entry.name} is yours. Thank you!`, "info")
		end
		return true
	end
end

local function onRequest(player: Player, rawKey: unknown, ...: unknown)
	if select("#", ...) > 0 or not on() then
		return
	end
	local key = Guard.oneOf(rawKey, LooksPackRules.KEYS)
	local save = DataService.get(player)
	if key == nil or save == nil then
		return
	end
	local clock = os.clock()
	-- (accessoryPacks) a pack with its own switch is sold only while that one is on too
	local selling = LooksPackRules.selling(key, LiveFlags.isOn)
	if
		not LooksPackRules.mayPrompt(selling, key, (save :: any).packs, lastPrompt[player], clock)
	then
		return
	end
	if PurchaseService.prompt(player, key) then
		lastPrompt[player] = clock
	end
end

function LooksPackService.Init(_services: { [string]: any }) end

function LooksPackService.Start()
	for _, key in LooksPackRules.KEYS do
		PurchaseService.register(key, grant(key))
	end
	NetService.on(
		LooksPackRules.REMOTE,
		{ perSecond = LooksPackRules.REQUEST_PER_SECOND, burst = 1 },
		onRequest
	)
	DataService.onLoaded:Connect(show)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastPrompt[player] = nil
	end)
end

return LooksPackService
