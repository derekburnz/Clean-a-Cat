--!strict
-- ReturnWhoService (switch returnWho, issue 5300): the custom event return_who (ReturnWhoRules), which new players come
-- back the next day. It has no loop of its own: FunnelService calls start, tick (once a second) and quit. All is read off
-- the save, the device is never asked. With the switch off it reads and sends nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ReturnWhoRules = require(Shared:WaitForChild("ReturnWhoRules"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ReturnWhoService = {}

type Visit = { startedAt: number, looked: boolean }
local visits: { [Player]: Visit } = {}

-- The player's save loaded.
function ReturnWhoService.start(player: Player)
	visits[player] = { startedAt = os.time(), looked = false }
end

-- Once a second, until the first look with the switch on: whether this visit is the return.
function ReturnWhoService.tick(player: Player)
	local visit = visits[player]
	if visit == nil or visit.looked or not LiveFlags.isOn(ReturnWhoRules.FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	visit.looked = true
	local fields = ReturnWhoRules.arrive(save.funnel, save.createdAt, visit.startedAt, os.time())
	if fields then
		Telemetry.event(player, ReturnWhoRules.EVENT, 1, fields)
	end
end

-- The save's last write: the player is leaving, or the server is closing.
function ReturnWhoService.quit(player: Player, save: SaveSchema.Save)
	ReturnWhoService.tick(player) -- a visit shorter than a second is a return too
	local visit = visits[player]
	visits[player] = nil
	if visit == nil or not LiveFlags.isOn(ReturnWhoRules.FLAG) then
		return
	end
	local words = ReturnWhoRules.words(
		Telemetry.played(player) or save.playSeconds,
		save.checkin.days > 0,
		next(save.workers) ~= nil
	)
	for _, fields in
		ReturnWhoRules.leave(save.funnel, save.createdAt, visit.startedAt, os.time(), words)
	do
		Telemetry.event(player, ReturnWhoRules.EVENT, 1, fields)
	end
end

return ReturnWhoService
