--!strict
-- CounterGrowService: the walk-in spa's counter is as long as the places the spa has bought (switch counterGrow,
-- issues 2000 and 1982; CounterRules has the rule and Derek's words). For each player's plot it takes the counter
-- pieces of places not bought yet out of the plot (kept in ServerStorage, so nothing is lost) and puts them back
-- when a Counter step is built, the player leaves or the switch goes off. It reads the save and moves models: no
-- remote, nothing saved. A plot whose counter has no such pieces (the small and big plots, or a server published
-- before Model-Agent's counter) is left alone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local CounterRules = require(Shared:WaitForChild("CounterRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local HOLDER = "CounterPiecesAway"

local CounterGrowService = {}

type Away = { piece: Instance, home: Instance, place: number }

local away: { [number]: { Away }? } = {} -- by plot slot: the pieces out of the plot now
local slots: { [Player]: number? } = {} -- the slot each player's counter was last set on

local function holder(): Instance
	local found = ServerStorage:FindFirstChild(HOLDER)
	if found then
		return found
	end
	local folder = Instance.new("Folder")
	folder.Name = HOLDER
	folder.Parent = ServerStorage
	return folder
end

-- Sets plot `slot`'s counter to `places` places (nil: every place stands).
local function set(slot: number, places: number?)
	local kept: { Away } = {}
	local now: { Away } = away[slot] or {}
	for _, entry in now do
		if not entry.home:IsDescendantOf(game) then
			entry.piece:Destroy() -- its plot was drawn again, and the new plot has pieces of its own
		elseif CounterRules.pieceShown(entry.place, places) then
			entry.piece.Parent = entry.home
		else
			table.insert(kept, entry)
		end
	end
	if places ~= nil then
		local plot = SpaLayout.plotModel(slot)
		if plot then
			for _, piece in plot:GetDescendants() do
				local place = CounterRules.pieceOf(piece.Name)
				local home = piece.Parent
				if
					place
					and home
					and (piece:IsA("Model") or piece:IsA("BasePart"))
					and not CounterRules.pieceShown(place, places)
				then
					local entry: Away = { piece = piece, home = home, place = place }
					table.insert(kept, entry)
				end
			end
			-- moved after the walk, so the list of descendants does not change under it; a barrier inside a place
			-- that goes too simply goes with it and comes back with it
			for _, entry in kept do
				if entry.piece:IsDescendantOf(plot) then
					entry.piece.Parent = holder()
				end
			end
		end
	end
	away[slot] = if #kept > 0 then kept else nil
end

-- The places `player`'s counter shows now, or nil for all of them.
local function placesFor(player: Player): number?
	if
		not LiveFlags.isOn(CounterRules.GROW_FLAG)
		or not SpaLayout.inside()
		or not BuildRules.counterStepsOn(LiveFlags.isOn)
	then
		return nil
	end
	local save = DataService.get(player)
	if save == nil then
		return nil
	end
	return BuildRules.counterPlaces(save.stations, LiveFlags.isOn)
end

local function refresh(player: Player)
	local slot = SpaLayout.slotOf(player)
	local last = slots[player]
	if last and last ~= slot then
		set(last, nil) -- the plot they left has its whole counter again
	end
	slots[player] = slot
	if slot then
		set(slot, placesFor(player))
	end
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

-- Sets `player`'s counter again: for a piece put into their plot after the last time (PassWearService's gingerbread
-- fronts for the wall counter, one a place, named as the counter's own pieces; issue 2579).
function CounterGrowService.refresh(player: Player)
	refresh(player)
end

function CounterGrowService.Init(_services: { [string]: any }) end

function CounterGrowService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		refresh(player)
	end)
	-- the plot drawn again (a Counter step built, the switches, a new plot): the counter follows
	StationService.onDrawn(function(player: Player, _folder: Folder)
		refresh(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local slot = slots[player]
		slots[player] = nil
		if slot then
			set(slot, nil) -- the next owner starts from the whole counter
		end
	end)
	for _, flag in { CounterRules.GROW_FLAG, BuildRules.COUNTER_STEPS_FLAG, BuildLineRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	refreshAll()
end

return CounterGrowService
