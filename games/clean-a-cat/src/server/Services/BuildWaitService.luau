--!strict
-- BuildWaitService (switch buildWait, issue 4590): the custom event build_wait (BuildWaitRules): whether players leave
-- while a build is running, and which. It has no loop of its own: FunnelService calls start, tick (once a second) and
-- quit. It only reads the save's running builds, so every way a build starts or ends is seen without a hook in
-- BuildService. No name or id goes out. With the switch off it keeps and sends nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local BuildWaitRules = require(Shared:WaitForChild("BuildWaitRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local BuildWaitService = {}

type Visit = { first: boolean, waits: BuildWaitRules.Waits }

local visits: { [Player]: Visit } = {}
local closing = false

local function send(player: Player, visit: Visit, ended: { BuildWaitRules.Ended })
	for _, one in ended do
		local value, fields = BuildWaitRules.event(one, visit.first)
		Telemetry.event(player, BuildWaitRules.EVENT, value, fields)
	end
end

-- The player's save loaded; `first` for a brand new one.
function BuildWaitService.start(player: Player, first: boolean)
	visits[player] = { first = first, waits = {} }
end

-- Once a second.
function BuildWaitService.tick(player: Player)
	local visit = visits[player]
	if visit == nil then
		return
	end
	if not LiveFlags.isOn(BuildWaitRules.FLAG) then
		if next(visit.waits) ~= nil then
			visit.waits = {} -- switched off: a wait with a gap in it would be wrong
		end
		return
	end
	local save = DataService.get(player)
	if save == nil or AdHold.waiting(player) then
		return -- (adHold) behind Roblox's ad before the game: not waiting for a build yet
	end
	send(
		player,
		visit,
		BuildWaitRules.follow(
			visit.waits,
			BuildRules.cleanBuilds(save.builds),
			BuildWaitRules.begun(save :: any),
			os.clock(),
			os.time()
		)
	)
end

-- The save's last write: the player is leaving, or the server is closing.
function BuildWaitService.quit(player: Player)
	BuildWaitService.tick(player) -- a build that ended in the last second was waited out, not left
	local visit = visits[player]
	visits[player] = nil
	if visit ~= nil and LiveFlags.isOn(BuildWaitRules.FLAG) then
		send(player, visit, BuildWaitRules.leave(visit.waits, closing, os.clock(), os.time()))
	end
end

function BuildWaitService.Init(_services: { [string]: any })
	-- in Init, so it is set before DataService lets go of the saves in its own BindToClose
	game:BindToClose(function()
		closing = true
	end)
end

return BuildWaitService
