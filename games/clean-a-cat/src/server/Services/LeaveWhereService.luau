--!strict
-- LeaveWhereService (switch leaveWhere, issue 4763): the custom event leave_where (LeaveWhereRules): whether a player was
-- away from their spa as they left the game. It has no loop of its own: FunnelService calls start, tick (once a second)
-- and quit. The server looks where the character stands itself; the device is never asked. The last look counts, because
-- by the time a player's save is let go the character and the plot may be gone. No name or id goes out. With the
-- switch off it looks at nothing and sends nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local HotelRules = require(Shared:WaitForChild("HotelRules"))
local LeaveWhereRules = require(Shared:WaitForChild("LeaveWhereRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownMapRules = require(Shared:WaitForChild("TownMapRules"))

local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local LeaveWhereService = {}

type Visit = { first: boolean, startedAt: number?, stay: LeaveWhereRules.Stay }
type Box = { at: number, model: Model, frame: CFrame, size: Vector3 }

local visits: { [Player]: Visit } = {}
local boxes: { [string]: Box } = {} -- by plot slot, "h" and the slot for its hotel
local closing = false

-- `at` in the middle of `model`'s box and in its axes, and the box's size. Measured again each BOX_SECONDS.
local function within(key: string, model: Model, at: Vector3, now: number): (Vector3, Vector3)
	local box = boxes[key]
	if box == nil or box.model ~= model or now - box.at > LeaveWhereRules.BOX_SECONDS then
		local frame, size = model:GetBoundingBox()
		box = { at = now, model = model, frame = frame, size = size }
		boxes[key] = box
	end
	local known = box :: Box
	return known.frame:PointToObjectSpace(at), known.size
end

local function look(player: Player, at: Vector3, now: number): LeaveWhereRules.Look
	local own = SpaLayout.slotOf(player)
	local plot = if own then SpaLayout.plotModel(own) else nil
	if own == nil or plot == nil then
		return { gap = nil, hotel = false, other = false }
	end
	local gap = TownMapRules.homeGap(within(tostring(own), plot, at, now))
	local seen: LeaveWhereRules.Look = { gap = gap, hotel = false, other = false }
	if gap <= TownMapRules.HOME_MARGIN then
		local hotel = SpaLayout.station(HotelRules.AREA_NAME, player)
		seen.hotel = hotel ~= nil and TownMapRules.homeGap(within(`h{own}`, hotel, at, now)) <= 0
		return seen
	end
	for slot = 1, SpaLayout.PLOT_COUNT do
		local other = if slot ~= own then SpaLayout.plotModel(slot) else nil
		if other and TownMapRules.homeGap(within(tostring(slot), other, at, now)) <= 0 then
			seen.other = true
			break
		end
	end
	return seen
end

-- The player's save loaded; `first` for a brand new one.
function LeaveWhereService.start(player: Player, first: boolean)
	visits[player] = { first = first, startedAt = nil, stay = LeaveWhereRules.new() }
end

-- Once a second.
function LeaveWhereService.tick(player: Player)
	local visit = visits[player]
	if visit == nil or AdHold.waiting(player) then
		return -- (adHold) behind Roblox's ad before the game: the session has not begun
	end
	local now = os.clock()
	if visit.startedAt == nil then
		visit.startedAt = now
	end
	if not LiveFlags.isOn(LeaveWhereRules.FLAG) then
		if visit.stay.place ~= "unknown" then
			visit.stay = LeaveWhereRules.new() -- switched off: a stay with a gap in it would be wrong
		end
		return
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		LeaveWhereRules.see(visit.stay, look(player, (root :: BasePart).Position, now), now)
	end
end

-- (questSteps, issue 5135) Where the player stood at the last look (LeaveWhereRules.PLACES); nil with nothing looked at.
function LeaveWhereService.place(player: Player): string?
	local visit = visits[player]
	return if visit then visit.stay.place else nil
end

-- The save's last write: the player is leaving, or the server is closing.
function LeaveWhereService.quit(player: Player)
	local visit = visits[player]
	visits[player] = nil
	if visit == nil or not LiveFlags.isOn(LeaveWhereRules.FLAG) or AdHold.waiting(player) then
		return
	end
	local now = os.clock()
	local value, fields =
		LeaveWhereRules.event(visit.stay, closing, now, now - (visit.startedAt or now), visit.first)
	Telemetry.event(player, LeaveWhereRules.EVENT, value, fields)
end

function LeaveWhereService.Init(_services: { [string]: any })
	-- in Init, so it is set before DataService lets go of the saves in its own BindToClose
	game:BindToClose(function()
		closing = true
	end)
end

return LeaveWhereService
