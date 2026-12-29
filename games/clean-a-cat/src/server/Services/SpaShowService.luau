--!strict
-- SpaShowService: the spa's show pieces stand from their tier on (switch spaTiers, issue 1989; SpaTierRules has the
-- rule and Derek's words; Model-Agent's child Models named ..._Show_Tier<n>_... in each plot, style guide; a piece
-- named ..._Show_TierOnly<n>_... stands at that tier alone, for a front the next tier replaces). For each
-- player's plot it takes the show pieces of tiers the spa does not have yet out of the plot (kept in ServerStorage,
-- so nothing is lost) and puts them back when a tier up is built, the player leaves or the switch goes off. It reads
-- the save and moves models: no remote, nothing saved. A plot with no such pieces is left alone. Built as
-- CounterGrowService is, which does the same for the counter's places.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local StationService = require(script.Parent:WaitForChild("StationService"))

local HOLDER = "SpaShowPiecesAway"

local SpaShowService = {}

type Away = { piece: Instance, home: Instance, first: number, last: number }

local away: { [number]: { Away }? } = {} -- by plot slot: the pieces out of the plot now
local slots: { [Player]: number? } = {} -- the slot each player's spa was last set on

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

-- Sets plot `slot`'s show pieces for a spa of `tier` (nil: every piece stands).
local function set(slot: number, tier: number?)
	local kept: { Away } = {}
	local now: { Away } = away[slot] or {}
	for _, entry in now do
		if not entry.home:IsDescendantOf(game) then
			entry.piece:Destroy() -- its plot was drawn again, and the new plot has pieces of its own
		elseif SpaTierRules.pieceShown(entry.first, entry.last, tier) then
			entry.piece.Parent = entry.home
		else
			table.insert(kept, entry)
		end
	end
	if tier ~= nil then
		local plot = SpaLayout.plotModel(slot)
		if plot then
			-- the show pieces are Models in the plot; their parts carry the same name, so only Models count
			for _, piece in plot:GetDescendants() do
				local first, last = SpaTierRules.showTiers(piece.Name)
				local home = piece.Parent
				if
					first
					and last
					and home
					and piece:IsA("Model")
					and not SpaTierRules.pieceShown(first, last, tier)
				then
					local entry: Away = { piece = piece, home = home, first = first, last = last }
					table.insert(kept, entry)
				end
			end
			-- moved after the walk, so the list of descendants does not change under it
			for _, entry in kept do
				if entry.piece:IsDescendantOf(plot) then
					entry.piece.Parent = holder()
				end
			end
		end
	end
	away[slot] = if #kept > 0 then kept else nil
end

-- The show pieces out of plot `slot` now, standing where they stood (FinaleShowService copies them).
function SpaShowService.away(slot: number): { Instance }
	local pieces: { Instance } = {}
	for _, entry in away[slot] or {} :: { Away } do
		table.insert(pieces, entry.piece)
	end
	return pieces
end

-- The tier `player`'s spa shows now, or nil for every piece.
local function tierFor(player: Player): number?
	if not (LiveFlags.isOn(SpaTierRules.FLAG) and LiveFlags.isOn(BuildLineRules.FLAG)) then
		return nil
	end
	local save = DataService.get(player)
	if save == nil then
		return nil
	end
	return SpaTierRules.tier(save.stations)
end

local function refresh(player: Player)
	local slot = SpaLayout.slotOf(player)
	local last = slots[player]
	if last and last ~= slot then
		set(last, nil) -- the plot they left has every show piece again
	end
	slots[player] = slot
	if slot then
		set(slot, tierFor(player))
	end
end

local function refreshAll()
	for _, player in Players:GetPlayers() do
		refresh(player)
	end
end

function SpaShowService.Init(_services: { [string]: any }) end

function SpaShowService.Start()
	DataService.onLoaded:Connect(function(player: Player)
		refresh(player)
	end)
	-- the plot drawn again (a tier up built, the switches, a new plot): the show pieces follow
	StationService.onDrawn(function(player: Player, _folder: Folder)
		refresh(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		local slot = slots[player]
		slots[player] = nil
		if slot then
			set(slot, nil) -- the next owner starts from every piece, and their own tier sets it
		end
	end)
	for _, flag in { SpaTierRules.FLAG, BuildLineRules.FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(refreshAll)
	end
	refreshAll()
end

return SpaShowService
