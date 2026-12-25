--!strict
-- VisitFunnelService (switch visitFunnel, issue 4532): the funnel visit_v1 (VisitFunnelRules), one run per visit. It
-- keeps no clock and no loop of its own: FunnelService, which knows the device and the moment a save loads, calls
-- start, tick (once a second) and quit. Time is Telemetry.sessionSeconds, so an ad before the game does not count.
-- Fields: 1 the device, 2 first_session or later_session, 3 the ad campaign's word (adWord) for a save that has one.
-- No name or id goes out: a visit's session id is a random GUID. Sends nothing with the switch off.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdWordRules = require(Shared:WaitForChild("AdWordRules"))
local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))
local VisitFunnelRules = require(Shared:WaitForChild("VisitFunnelRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local VisitFunnelService = {}

type Visit = {
	id: string,
	loadedAt: number, -- os.clock() of the save's load: joined waits for the device until DEVICE_WAIT after it
	first: boolean, -- a brand new save as it loaded
	seconds: number, -- how long the visit had lasted at the last tick
	step: number, -- the last step sent
}

local visits: { [Player]: Visit } = {}

local function fieldsOf(player: Player, visit: Visit, device: string): { string }
	local fields = { device, if visit.first then "first_session" else "later_session" }
	local save = DataService.get(player)
	-- a later visit only reads the word its save kept: this join is not the one that brought the player
	if visit.first or (save ~= nil and AdWordRules.kept(save.funnel) ~= nil) then
		return Telemetry.adFields(player, fields)
	end
	return fields
end

local function send(player: Player, visit: Visit, device: string)
	local due = VisitFunnelRules.due(visit.step, visit.seconds)
	if #due == 0 then
		return
	end
	local fields = fieldsOf(player, visit, device)
	for _, step in due do
		local sent = Telemetry.tabTry(
			player,
			VisitFunnelRules.FLAG,
			VisitFunnelRules.FUNNEL,
			VisitFunnelRules.STEPS,
			visit.id,
			step,
			fields
		)
		if not sent then
			return -- the switch is off
		end
		visit.step = step
	end
end

-- The player's save loaded; `first` for a brand new one.
function VisitFunnelService.start(player: Player, first: boolean)
	visits[player] = {
		id = HttpService:GenerateGUID(false),
		loadedAt = os.clock(),
		first = first,
		seconds = 0,
		step = 0,
	}
end

-- Once a second. `device` is nil until the client said it: Roblox filters a funnel on its first step only.
function VisitFunnelService.tick(player: Player, device: string?)
	local visit = visits[player]
	if visit == nil then
		return
	end
	visit.seconds = Telemetry.sessionSeconds(player)
	if device == nil and os.clock() - visit.loadedAt < TelemetryRules.DEVICE_WAIT then
		return
	end
	send(player, visit, device or "unknown")
end

-- The save's last write: a player who left before the device came still counts as joined.
function VisitFunnelService.quit(player: Player, device: string?)
	local visit = visits[player]
	visits[player] = nil
	if visit ~= nil then
		send(player, visit, device or "unknown")
	end
end

return VisitFunnelService
