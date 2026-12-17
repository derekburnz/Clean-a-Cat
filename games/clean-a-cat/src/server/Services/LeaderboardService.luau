--!strict
-- LeaderboardService: the three leaderboards on Bubble Square (issue 2049, LeaderboardRules), behind the switch
-- townBoards, off by default, and only while the ring is the placed layout (SpaLayout.ring), where the boards' model
-- stands (TownPropRules, TownMapService).
--
-- Scores, kept in OrderedDataStores keyed by user id (LeaderboardRules.storeName; dev and live are apart because
-- they are different experiences):
--   Washers: each hand wash (the `wash_done` event SpaService already logs) adds one to all time and this week.
--   Collectors: all time is the save's Cat Index entries found; this week adds what was found this week.
--   Best spa: the coins a minute of spa earnings only (wash pay and helper washes, heard from Telemetry.onEconomy;
--   LeaderboardRules.isEarning, rate) at its best, all time and this week. Rewards never count.
-- A player's own scores are read once when their save loads. Changes are written at most once each
-- LeaderboardRules.WRITE_SECONDS a player (and on leave and server close), only for what changed. The tops are read
-- each LeaderboardRules.READ_SECONDS; names are display names (Roblox filters them), and no user id leaves the
-- server. The tops go to every device in a ReplicatedStorage attribute, each player's own places in a Player
-- attribute, and the all time leaders get the crown attribute; LeaderboardController draws all of it. No remote.
--
-- (issue 3319, switch playBoard) Playtime: minutes played, counted here on the server's own clock each sample
-- (nothing a device says counts). All time is the save's play time (Telemetry.played, else save.playSeconds) in
-- whole minutes; this week adds the minutes that pass while the switch is on. It writes at most once each
-- LeaderboardRules.PLAY_WRITE_SECONDS a player and on leave. With the switch off no Playtime store is read or
-- written; when it flips, every player's scores are written and read again.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AdHold = require(Shared:WaitForChild("AdHold"))
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local LeaderboardService = {}

type Scores = { [string]: { [string]: number } } -- board key -> period -> number
type State = {
	ready: boolean, -- own scores read
	week: number,
	own: Scores, -- what the player has now
	pending: Scores, -- "add" amounts not written yet
	dirty: { [string]: { [string]: boolean } },
	lastWrite: number,
	found: number, -- Cat Index entries found at the last look
	earned: number, -- spa earnings since the last sample (LeaderboardRules.isEarning)
	rises: { number },
	writing: boolean,
	playAt: number, -- os.clock at the last sample (issue 3319)
	playCarry: number, -- seconds played not yet a whole minute
	slowWrite: { [string]: number }, -- board key -> os.time of its last write, for boards with writeSeconds
}

local states: { [Player]: State } = {}
local stores: { [string]: OrderedDataStore } = {}
local names: { [number]: string } = {}
type Page = { { key: string, value: number } }
-- the last read, so a newcomer's places show before the next one
local lastPages: { [string]: { [string]: Page } }? = nil
local warned = false

local function on(): boolean
	return LiveFlags.isOn(LeaderboardRules.FLAG) and SpaLayout.ring()
end

-- (issue 3319) The Playtime board is kept and shown.
local function playOn(): boolean
	return LiveFlags.isOn(LeaderboardRules.PLAY_FLAG)
end

local function warnOnce(message: string)
	if not warned then
		warned = true
		warn(`[LeaderboardService] {message}`)
	end
end

local function storeFor(board: string, period: string, week: number): OrderedDataStore?
	local name = LeaderboardRules.storeName(board, period, week)
	local cached = stores[name]
	if cached then
		return cached
	end
	local ok, made = pcall(function(): OrderedDataStore
		return DataStoreService:GetOrderedDataStore(name)
	end)
	if not ok then
		warnOnce(`no OrderedDataStore: {made}`)
		return nil
	end
	stores[name] = made
	return made
end

local function scores(): Scores
	local out: Scores = {}
	for _, board in LeaderboardRules.BOARDS do
		out[board.key] = { all = 0, week = 0 }
	end
	return out
end

local function flags(): { [string]: { [string]: boolean } }
	local out: { [string]: { [string]: boolean } } = {}
	for _, board in LeaderboardRules.BOARDS do
		out[board.key] = { all = false, week = false }
	end
	return out
end

local function kindOf(board: LeaderboardRules.Board, period: string): LeaderboardRules.Kind
	return if period == "week" then board.weekKind else board.allKind
end

local function anyDirty(state: State): boolean
	for _, byPeriod in state.dirty do
		for _, isDirty in byPeriod do
			if isDirty then
				return true
			end
		end
	end
	return false
end

-- Writes what changed, one call a board and period. A failed call stays dirty for the next turn.
local function flush(player: Player, force: boolean?)
	local state = states[player]
	if state == nil or not state.ready or state.writing then
		return
	end
	local now = os.time()
	if not LeaderboardRules.writeDue(state.lastWrite, now, anyDirty(state), force) then
		return
	end
	state.writing = true
	state.lastWrite = now
	local key = tostring(player.UserId)
	for _, board in LeaderboardRules.tracked(playOn()) do
		-- (issue 3319) a board whose score changes every minute waits for its own turn
		local last = state.slowWrite[board.key] or -math.huge
		if not LeaderboardRules.boardDue(board, last, now, force) then
			continue
		end
		for _, period in LeaderboardRules.PERIODS do
			if not state.dirty[board.key][period] then
				continue
			end
			state.slowWrite[board.key] = now
			local store = storeFor(board.key, period, state.week)
			if store == nil then
				continue
			end
			local kind = kindOf(board, period)
			-- cleared before the call, so a change that comes in while it runs is written next time
			state.dirty[board.key][period] = false
			local ok, err
			if kind == "add" then
				local amount = state.pending[board.key][period]
				ok, err = pcall(function()
					store:IncrementAsync(key, amount)
				end)
				if ok then
					state.pending[board.key][period] -= amount
				end
			elseif kind == "set" then
				local value = state.own[board.key][period]
				ok, err = pcall(function()
					store:SetAsync(key, value)
				end)
			else
				local value = state.own[board.key][period]
				ok, err = pcall(function()
					store:UpdateAsync(key, function(old: any): any
						return math.max(LeaderboardRules.clean(old), value)
					end)
				end)
			end
			if not ok then
				state.dirty[board.key][period] = true
				warnOnce(`write failed: {err}`)
			end
		end
	end
	state.writing = false
end

-- The player's own places from the last read and their own scores now.
local function sendPlaces(player: Player)
	local state = states[player]
	local pages = lastPages
	if state == nil or not state.ready or pages == nil or not on() then
		return
	end
	local places: LeaderboardRules.Places = {}
	for _, board in LeaderboardRules.BOARDS do
		places[board.key] = {}
		for _, period in LeaderboardRules.PERIODS do
			local page: Page? = if pages[board.key] then pages[board.key][period] else nil
			places[board.key][period] = {
				place = if page then LeaderboardRules.placeIn(page, player.UserId) else nil,
				score = state.own[board.key][period],
			}
		end
	end
	player:SetAttribute(LeaderboardRules.PLACES_ATTRIBUTE, HttpService:JSONEncode(places))
end

-- Reads the player's own scores once their save has loaded.
local function start(player: Player)
	if states[player] ~= nil or not on() then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local state: State = {
		ready = false,
		week = LeaderboardRules.week(os.time()),
		own = scores(),
		pending = scores(),
		dirty = flags(),
		lastWrite = -math.huge,
		found = LeaderboardRules.found(save.index),
		earned = 0,
		rises = {},
		writing = false,
		playAt = os.clock(),
		playCarry = 0,
		slowWrite = {},
	}
	states[player] = state
	local key = tostring(player.UserId)
	for _, board in LeaderboardRules.tracked(playOn()) do
		for _, period in LeaderboardRules.PERIODS do
			local store = storeFor(board.key, period, state.week)
			if store ~= nil then
				local ok, value = pcall(function(): unknown
					local stored: unknown = store:GetAsync(key)
					return stored
				end)
				if ok then
					state.own[board.key][period] = LeaderboardRules.clean(value)
				end
			end
		end
	end
	if states[player] ~= state then
		return -- left while reading
	end
	-- adds that came in while reading land on top of the stored score
	for _, board in LeaderboardRules.BOARDS do
		for _, period in LeaderboardRules.PERIODS do
			state.own[board.key][period] += state.pending[board.key][period]
		end
	end
	if state.own.Collectors.all ~= state.found then
		state.own.Collectors.all = state.found
		state.dirty.Collectors.all = true
	end
	if playOn() then
		local played = LeaderboardRules.minutes(Telemetry.played(player) or save.playSeconds)
		if state.own.Playtime.all ~= played then
			state.own.Playtime.all = played
			state.dirty.Playtime.all = true
		end
	end
	state.ready = true
	sendPlaces(player)
end

local function stop(player: Player)
	flush(player, true)
	states[player] = nil
end

local function onEvent(player: Player, name: string, _value: number?)
	if name ~= "wash_done" or not on() then
		return
	end
	local state = states[player]
	if state == nil then
		return
	end
	for _, period in LeaderboardRules.PERIODS do
		state.pending.Washers[period] += 1
		state.own.Washers[period] += 1
		state.dirty.Washers[period] = true
	end
end

-- Spa earnings for the best spa (wash pay and helper washes only; LeaderboardRules.isEarning).
local function onEconomy(
	player: Player,
	currency: string,
	flow: string,
	_type: string,
	sku: string,
	amount: number
)
	local state = states[player]
	if state == nil or not on() or not LeaderboardRules.isEarning(currency, flow, sku) then
		return
	end
	state.earned += math.max(LeaderboardRules.clean(amount), 0)
end

-- Each sample: the week turning over, the spa earnings for the best spa, new Cat Index entries, then a write if due.
local function sample(player: Player, state: State)
	local save = DataService.get(player)
	if save == nil or not state.ready then
		return
	end
	local week = LeaderboardRules.week(os.time())
	if week ~= state.week then
		flush(player, true) -- the old week's last changes go to the old week's store
		state.week = week
		for _, board in LeaderboardRules.BOARDS do
			state.own[board.key].week = 0
			state.pending[board.key].week = 0
			state.dirty[board.key].week = false
		end
	end
	LeaderboardRules.pushRise(state.rises, state.earned)
	state.earned = 0
	local rate = LeaderboardRules.rate(state.rises)
	for _, period in LeaderboardRules.PERIODS do
		if rate > state.own.BestSpa[period] then
			state.own.BestSpa[period] = rate
			state.dirty.BestSpa[period] = true
		end
	end
	local found = LeaderboardRules.found(save.index)
	if found > state.found then
		local more = found - state.found
		state.own.Collectors.week += more
		state.pending.Collectors.week += more
		state.dirty.Collectors.week = true
	end
	if found ~= state.found then
		state.found = found
		state.own.Collectors.all = found
		state.dirty.Collectors.all = true
	end
	-- (issue 3319) time played, by this server's clock; (adHold, issue 3470) never time behind Roblox's pre-roll ad
	local clock = os.clock()
	if playOn() and not AdHold.waiting(player) then
		local more: number
		more, state.playCarry =
			LeaderboardRules.takeMinutes(state.playCarry + math.max(clock - state.playAt, 0))
		if more > 0 then
			state.own.Playtime.week += more
			state.pending.Playtime.week += more
			state.dirty.Playtime.week = true
		end
		local played = LeaderboardRules.minutes(Telemetry.played(player) or save.playSeconds)
		if played ~= state.own.Playtime.all then
			state.own.Playtime.all = played
			state.dirty.Playtime.all = true
		end
	end
	state.playAt = clock
	flush(player)
end

-- Display names for user ids, cached; ids Roblox cannot name are left out.
local function nameAll(ids: { number })
	local missing: { number } = {}
	for _, id in ids do
		if names[id] == nil then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(function(): { any }
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	if not ok then
		warnOnce(`names failed: {infos}`)
		return
	end
	for _, info in infos do
		local id: unknown = info.Id
		local display: unknown = info.DisplayName
		if type(id) == "number" and type(display) == "string" then
			names[id] = display
		end
	end
end

-- Reads every board's top, then sends the tops, each player's places and the crowns.
local function readAll()
	local week = LeaderboardRules.week(os.time())
	local pages: { [string]: { [string]: Page } } = {}
	local ids: { number } = {}
	local play = playOn()
	for _, board in LeaderboardRules.BOARDS do
		pages[board.key] = { all = {}, week = {} } -- a board not kept now (Playtime, switch off) stays empty
	end
	for _, board in LeaderboardRules.tracked(play) do
		for _, period in LeaderboardRules.PERIODS do
			local entries: Page = {}
			local store = storeFor(board.key, period, week)
			if store ~= nil then
				local ok, page = pcall(function(): { any }
					return store:GetSortedAsync(false, LeaderboardRules.READ_TOP):GetCurrentPage()
				end)
				if ok then
					for _, entry in page do
						local key: unknown = entry.key
						if type(key) == "string" then
							table.insert(
								entries,
								{ key = key, value = LeaderboardRules.clean(entry.value) }
							)
						end
					end
				else
					warnOnce(`read failed: {page}`)
				end
			end
			pages[board.key][period] = entries
			for i = 1, math.min(#entries, LeaderboardRules.SHOWN) do
				local id = tonumber(entries[i].key)
				if id ~= nil then
					table.insert(ids, id)
				end
			end
		end
	end
	nameAll(ids)
	local tops: LeaderboardRules.Tops = {}
	local firsts: { [string]: string? } = {}
	for _, board in LeaderboardRules.BOARDS do
		tops[board.key] = {}
		for _, period in LeaderboardRules.PERIODS do
			local rows: { LeaderboardRules.Row } = {}
			local entries = pages[board.key][period]
			for i = 1, math.min(#entries, LeaderboardRules.SHOWN) do
				local id = tonumber(entries[i].key)
				local name = if id ~= nil then names[id] else nil
				if name ~= nil and entries[i].value > 0 then
					-- the id draws the row's face on every device (issue 2883); it is never shown as text
					table.insert(rows, { name = name, score = entries[i].value, id = id })
				end
			end
			tops[board.key][period] = rows
		end
		-- a crown only for a board that is on a screen (issue 3319: Washers is not while Playtime has its screen)
		local first = pages[board.key].all[1]
		firsts[board.key] = if first ~= nil
				and first.value > 0
				and LeaderboardRules.onScreen(board, play)
			then first.key
			else nil
	end
	if not on() then
		return
	end
	lastPages = pages
	ReplicatedStorage:SetAttribute(LeaderboardRules.ATTRIBUTE, HttpService:JSONEncode(tops))
	local leaders = LeaderboardRules.leaders(firsts)
	for _, player in Players:GetPlayers() do
		player:SetAttribute(
			LeaderboardRules.CROWN_ATTRIBUTE,
			if leaders[tostring(player.UserId)] then true else nil
		)
		sendPlaces(player)
	end
end

-- The switch or the ring went off: nothing more is written or shown.
local function clear()
	ReplicatedStorage:SetAttribute(LeaderboardRules.ATTRIBUTE, nil)
	for _, player in Players:GetPlayers() do
		player:SetAttribute(LeaderboardRules.CROWN_ATTRIBUTE, nil)
		player:SetAttribute(LeaderboardRules.PLACES_ATTRIBUTE, nil)
	end
end

-- (issue 3343) The Top Players look on the board itself: while the boards and the Playtime switch are on, the layer
-- model stands on the board whose screen Playtime takes; else it is taken away. It follows the board when the row is
-- placed again or swapped for the four board row. Looks only: anchored, no collision, touch or query.
local function dressBoard(want: boolean)
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	if town == nil then
		return -- the layer went with the town
	end
	local placed = town:FindFirstChild(LeaderboardRules.PLAY_LAYER_NAME)
	local board = if want
		then LeaderboardRules.boardIn(
			LeaderboardRules.rowIn(town, TownPropRules.FOLDER),
			LeaderboardRules.PLAY_TAKES
		)
		else nil
	if board == nil then
		if placed then
			placed:Destroy()
		end
		return
	end
	if placed == nil or not placed:IsA("Model") then
		if placed then
			placed:Destroy()
		end
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		local asset = if assets
			then assets:FindFirstChild(LeaderboardRules.PLAY_LAYER_ASSET)
			else nil
		if asset == nil or not asset:IsA("Model") then
			return
		end
		local model = (asset :: Model):Clone()
		model.Name = LeaderboardRules.PLAY_LAYER_NAME
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then
				local part = item :: BasePart
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
			end
		end
		model.Parent = town
		placed = model
	end
	local layer = placed :: Model
	local at: unknown = layer:GetAttribute(LeaderboardRules.BOARD_AT_ATTRIBUTE)
	if typeof(at) ~= "Vector3" then
		layer:Destroy() -- a model without its board's place cannot be stood on a board
		return
	end
	local pivot = LeaderboardRules.layerPivot(board:GetPivot(), at :: Vector3)
	if layer:GetPivot() ~= pivot then
		layer:PivotTo(pivot)
	end
end

function LeaderboardService.Init(_services: { [string]: any }) end

function LeaderboardService.Start()
	Telemetry.onEvent(onEvent)
	Telemetry.onEconomy(onEconomy)
	DataService.onLoaded:Connect(function(player: Player)
		task.spawn(start, player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		task.spawn(stop, player)
	end)
	game:BindToClose(function()
		local left = 0
		for player in states do
			left += 1
			task.spawn(function()
				flush(player, true)
				left -= 1
			end)
		end
		local deadline = os.clock() + 20
		while left > 0 and os.clock() < deadline do
			task.wait(0.5)
		end
	end)
	task.spawn(function()
		local lastRead = -math.huge
		local wasOn = false
		local wasPlay = playOn()
		while true do
			task.wait(LeaderboardRules.RATE_SAMPLE)
			local isOn = on()
			-- (issue 3319) the Playtime switch flipped: write what is owed, then read every player's scores again
			-- with or without that board, and the tops with them
			local play = playOn()
			dressBoard(isOn and play) -- (issue 3343) the board wears the Top Players look with its screen
			if play ~= wasPlay then
				wasPlay = play
				if isOn and wasOn then
					local again: { Player } = {}
					for player in states do
						table.insert(again, player)
					end
					for _, player in again do
						task.spawn(function()
							stop(player)
							if player.Parent ~= nil then
								start(player)
							end
						end)
					end
					lastRead = -math.huge
				end
			end
			if not isOn then
				if wasOn then
					local leaving: { Player } = {}
					for player in states do
						table.insert(leaving, player)
					end
					for _, player in leaving do
						task.spawn(stop, player)
					end
					lastPages = nil
					clear()
				end
				wasOn = false
				continue
			end
			if not wasOn then
				for _, player in Players:GetPlayers() do
					task.spawn(start, player) -- players already in when the switch came on
				end
			end
			wasOn = true
			for player, state in states do
				task.spawn(sample, player, state)
			end
			if os.clock() - lastRead >= LeaderboardRules.READ_SECONDS then
				lastRead = os.clock()
				task.spawn(readAll)
			end
		end
	end)
end

return LeaderboardService
