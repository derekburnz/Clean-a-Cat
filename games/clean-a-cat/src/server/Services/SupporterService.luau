--!strict
-- SupporterService: the Top Supporters board on Bubble Square (issue 2351, SupporterRules), behind the switch
-- topSupporters, off by default, and only while the ring is the placed layout (SpaLayout.ring).
--
--   SupporterService.count(player, save, robux)   adds a purchase Roblox reported to save.supporter. PurchaseService
--                                                 calls it with a receipt's CurrencySpent right after the grant, so
--                                                 it is stored in the same write as the receipt (never twice);
--                                                 PassService with the pass's price once a pass bought in game is
--                                                 new. Never from anything a client sends. Does not yield.
--
-- The total is copied to the OrderedDataStore SupporterRules.STORE keyed by user id: on join (so the store always
-- matches the save), after a purchase, at most once each SupporterRules.WRITE_SECONDS, and on leave. A player who
-- hides themselves (RequestSupporterHide) has their entry taken out at once and leaves the board on this server
-- right away. The top is read each SupporterRules.READ_SECONDS; display names come from Roblox (filtered by it) and
-- no user id leaves the server (but see supporterAmounts below). Every device gets the rows (names and places) in a
-- ReplicatedStorage attribute, and each player their own place, thank you and hidden marks in Player attributes; SupporterBoardController
-- draws them on board 4 of the leaderboards' four board row (issue 2415: TownMapService stands that row while
-- topSupporters and townBoards are on), else on a placeholder stand this service puts on the square (townBoards off,
-- or the row's model missing). The placeholder goes as soon as the row's board 4 stands.
--
-- (issue 4712, switch supporterAmounts) The rows also carry each player's total and user id (the face), and the board no
-- longer waits for the next read: a purchase, a hide and a player's join put this server's players into the last read at
-- what their saves say (SupporterRules.withHere) and send it at once. That costs no store call. Other servers get it
-- from the store: the write a few seconds after the purchase, then their next read. A player's own total goes to them
-- alone (the remote SupporterTotal; a Player attribute would reach every device). A hide is remembered here for
-- HIDE_KEPT seconds after its player leaves, so a read that still holds their entry does not show them again.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaderboardRules = require(Shared:WaitForChild("LeaderboardRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveSchema = require(Shared:WaitForChild("SaveSchema"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local SupporterRules = require(Shared:WaitForChild("SupporterRules"))
local TownPropRules = require(Shared:WaitForChild("TownPropRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))

local SupporterService = {}

local TICK = 2 -- seconds between looks at writes, the board and the switch

-- record: the save's supporter field as last changed here, kept so the last write on leave does not need the save
-- (DataService may release it first)
type State = {
	record: SupporterRules.Record,
	dirty: boolean,
	urgent: boolean,
	lastWrite: number,
	writing: boolean,
}

local states: { [Player]: State } = {}
local names: { [number]: string } = {}
local lastPage: { SupporterRules.Entry }? = nil
local store: OrderedDataStore? = nil
local hides: { [number]: number } = {} -- (supporterAmounts) user id -> os.clock() until which they stay off the board
local warned = false

local function on(): boolean
	return LiveFlags.isOn(SupporterRules.FLAG) and SpaLayout.ring()
end

local function amountsOn(): boolean
	return LiveFlags.isOn(SupporterRules.AMOUNTS_FLAG)
end

local function warnOnce(message: string)
	if not warned then
		warned = true
		warn(`[SupporterService] {message}`)
	end
end

local function storeOf(): OrderedDataStore?
	if store then
		return store
	end
	local ok, made = pcall(function(): OrderedDataStore
		return DataStoreService:GetOrderedDataStore(SupporterRules.STORE)
	end)
	if not ok then
		warnOnce(`no OrderedDataStore: {made}`)
		return nil
	end
	store = made
	return made
end

local function stateOf(player: Player): State
	local state = states[player]
	if state == nil then
		state = {
			record = SupporterRules.clean(nil),
			dirty = false,
			urgent = false,
			lastWrite = -math.huge,
			writing = false,
		}
		states[player] = state
	end
	return state
end

local function setAttribute(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function showMarks(player: Player, record: SupporterRules.Record)
	setAttribute(player, SupporterRules.SUPPORTED_ATTRIBUTE, if record.spent > 0 then true else nil)
	setAttribute(player, SupporterRules.HIDDEN_ATTRIBUTE, if record.hidden then true else nil)
end

-- Writes the player's entry if it changed: their total while shown, no entry while hidden. A failed call stays
-- dirty for the next turn.
local function flush(player: Player, force: boolean?)
	local state = states[player]
	if state == nil or state.writing or not state.dirty then
		return
	end
	local now = os.clock()
	local gap = if state.urgent then SupporterRules.URGENT_SECONDS else SupporterRules.WRITE_SECONDS
	if not force and now - state.lastWrite < gap then
		return
	end
	local target = storeOf()
	if target == nil then
		return
	end
	local record = state.record
	local value = SupporterRules.stored(record)
	if value == nil and not record.hidden then
		state.dirty = false -- nothing spent and shown: no entry to write
		return
	end
	state.writing = true
	state.lastWrite = now
	-- cleared before the call, so a change that comes in while it runs is written next time
	state.dirty = false
	state.urgent = false
	local key = tostring(player.UserId)
	local ok, err = pcall(function()
		if value == nil then
			target:RemoveAsync(key)
		else
			target:SetAsync(key, value)
		end
	end)
	if not ok then
		state.dirty = true
		warnOnce(`write failed: {err}`)
	end
	state.writing = false
end

-- (supporterAmounts) The player's own total, to them alone, for the foot of the board.
local function sendTotal(player: Player, record: SupporterRules.Record)
	if amountsOn() then
		NetService.fire(player, SupporterRules.TOTAL_REMOTE, record.spent)
	end
end

-- (supporterAmounts) Keeps a player off this server's board for as long as they are here, or lets them back on it.
local function keepHidden(player: Player, hidden: boolean)
	if hidden then
		hides[player.UserId] = math.huge
	else
		hides[player.UserId] = nil
	end
end

local publish: () -> ()

function SupporterService.count(player: Player, save: SaveSchema.Save, robux: unknown)
	if not on() then
		return
	end
	local amount = SupporterRules.spend(robux)
	if amount <= 0 then
		return
	end
	local record = SupporterRules.add(save.supporter, amount)
	save.supporter = record
	showMarks(player, record)
	local state = stateOf(player)
	state.record = record
	state.dirty = true
	state.urgent = true -- a new supporter shows on the next read, not a minute later
	if amountsOn() then
		sendTotal(player, record)
		publish()
	end
end

-- Hidden players in this server, whose store entry may not be gone yet.
local function hiddenHere(key: string): boolean
	local id = tonumber(key)
	local untilWhen = if id then hides[id] else nil
	if untilWhen ~= nil and os.clock() < untilWhen then
		return true
	end
	local player = if id then Players:GetPlayerByUserId(id) else nil
	return player ~= nil and player:GetAttribute(SupporterRules.HIDDEN_ATTRIBUTE) == true
end

-- (supporterAmounts) The last read with this server's players at what their saves say now. Kept as the last read, so a
-- player who buys and leaves does not fall back until the next one.
local function freshen(page: { SupporterRules.Entry }): { SupporterRules.Entry }
	local here: { [string]: number } = {}
	for player, state in states do
		here[tostring(player.UserId)] = SupporterRules.stored(state.record) or 0
		names[player.UserId] = player.DisplayName
	end
	return SupporterRules.withHere(page, here)
end

-- Sends the board from the last read: the rows to every device and each player's own place.
publish = function()
	local page = lastPage
	if page == nil or not on() then
		return
	end
	local amounts = amountsOn()
	if amounts then
		page = freshen(page)
		lastPage = page
	end
	local rows, byKey = SupporterRules.board(page, function(key: string): string?
		local id = tonumber(key)
		return if id then names[id] else nil
	end, hiddenHere, amounts)
	ReplicatedStorage:SetAttribute(SupporterRules.ATTRIBUTE, HttpService:JSONEncode(rows))
	for _, player in Players:GetPlayers() do
		setAttribute(player, SupporterRules.PLACE_ATTRIBUTE, byKey[tostring(player.UserId)])
	end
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

local function readTop()
	local target = storeOf()
	if target == nil then
		return
	end
	local ok, page = pcall(function(): { any }
		return target:GetSortedAsync(false, SupporterRules.READ_TOP):GetCurrentPage()
	end)
	if not ok then
		warnOnce(`read failed: {page}`)
		return
	end
	local entries: { SupporterRules.Entry } = {}
	local ids: { number } = {}
	for _, entry in page do
		local key: unknown = entry.key
		local value: unknown = entry.value
		if type(key) == "string" and type(value) == "number" then
			table.insert(entries, { key = key, value = value })
			local id = tonumber(key)
			-- enough names to fill the board past a few hidden or nameless entries
			if id ~= nil and #ids < SupporterRules.SHOWN * 2 then
				table.insert(ids, id)
			end
		end
	end
	nameAll(ids)
	lastPage = entries
	publish()
end

-- The placeholder board on the square: placeholder parts (PH_) at SupporterRules.spotFrame, its front (-Z) to the
-- fountain and its Screen part for the controller's SurfaceGui. Made once while wanted, taken away when not, and
-- never while the leaderboards' row has a Supporters board (issue 2415).
local function findSpot(name: string): CFrame?
	local attachment = SpaLayout.townAttachment(name)
	return if attachment then attachment.WorldCFrame else nil
end

-- The town's own Spot_Supporters, else the leaderboards' spot turned round the fountain (SupporterRules.turnAngle).
local function spotFrame(): CFrame?
	local own = findSpot(SupporterRules.SPOT)
	if own then
		return own
	end
	local lead = findSpot(SupporterRules.LEAD_SPOT)
	local centre = findSpot(SupporterRules.CENTRE)
	if lead == nil or centre == nil then
		return nil
	end
	local toward = findSpot(SupporterRules.TOWARD_SPOT)
	local angle = SupporterRules.turnAngle(
		lead.Position,
		centre.Position,
		if toward then toward.Position else nil
	)
	local pivot = Vector3.new(centre.Position.X, lead.Position.Y, centre.Position.Z)
	return CFrame.new(pivot) * CFrame.Angles(0, angle, 0) * CFrame.new(-pivot) * lead
end

local function part(model: Model, name: string, size: Vector3, at: CFrame, colour: Color3): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.Size = size
	made.CFrame = at
	made.Color = colour
	made.Material = Enum.Material.SmoothPlastic
	made.TopSurface = Enum.SurfaceType.Smooth
	made.BottomSurface = Enum.SurfaceType.Smooth
	made.Parent = model
	return made
end

local function placeBoard(wanted: boolean)
	local folder = Workspace:FindFirstChild(SpaLayout.PLOTS_FOLDER)
	local town = if folder then folder:FindFirstChild(SpaLayout.RING_NAME) else nil
	local old = if town then town:FindFirstChild(SupporterRules.MODEL_NAME) else nil
	local onRow = LeaderboardRules.screenIn(
		LeaderboardRules.rowIn(town, TownPropRules.FOLDER),
		SupporterRules.RANKS
	) ~= nil
	if not wanted or town == nil or onRow then
		if old then
			old:Destroy()
		end
		return
	end
	if old then
		return
	end
	local spot = spotFrame()
	if spot == nil then
		warnOnce("no spot for the board")
		return
	end
	local model = Instance.new("Model")
	model.Name = SupporterRules.MODEL_NAME
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local wood = Color3.fromHex("8A5A3C")
	local cream = Color3.fromHex("FFF4DC")
	local gold = Color3.fromHex("F5C542")
	part(
		model,
		"PH_SupportersPostL",
		Vector3.new(0.6, 11.8, 0.6),
		spot * CFrame.new(-4.5, 5.9, 0),
		wood
	)
	part(
		model,
		"PH_SupportersPostR",
		Vector3.new(0.6, 11.8, 0.6),
		spot * CFrame.new(4.5, 5.9, 0),
		wood
	)
	part(
		model,
		"PH_SupportersPanel",
		Vector3.new(8.4, 9.6, 0.5),
		spot * CFrame.new(0, 6.6, 0),
		cream
	)
	part(model, "PH_SupportersTop", Vector3.new(9.6, 0.6, 0.9), spot * CFrame.new(0, 11.7, 0), gold)
	local screen = part(
		model,
		SupporterRules.SCREEN,
		SupporterRules.SCREEN_SIZE,
		spot * CFrame.new(0, 6.6, -0.28),
		cream
	)
	screen.CanCollide = false
	screen.CanQuery = false
	screen.CanTouch = false
	screen.CastShadow = false
	model.WorldPivot = spot
	model.Parent = town
end

local function onLoaded(player: Player, save: SaveSchema.Save)
	if not on() then
		return
	end
	local record = SupporterRules.clean(save.supporter)
	showMarks(player, record)
	local state = stateOf(player)
	state.record = record
	if record.spent > 0 or record.hidden then
		state.dirty = true -- the store follows the save, also after a write an old visit lost
	end
	if amountsOn() then
		keepHidden(player, record.hidden)
		sendTotal(player, record)
		publish() -- their row and their own place at once, not at the next read
	end
end

local function onHide(player: Player, raw: unknown)
	if not on() then
		return
	end
	local hidden = SupporterRules.parseHide(raw)
	local save = DataService.get(player)
	if hidden == nil or save == nil then
		return
	end
	local before = SupporterRules.clean(save.supporter)
	if before.hidden == hidden then
		return
	end
	local record = SupporterRules.withHidden(save.supporter, hidden)
	save.supporter = record
	showMarks(player, record)
	local state = stateOf(player)
	state.record = record
	state.dirty = true
	state.urgent = true
	if amountsOn() then
		keepHidden(player, hidden)
	end
	publish() -- off (or back on) this server's board at once
end

-- Waits for a write still running (flush skips while one is), then writes the newest state: a hide tapped just
-- before a leave or a shutdown always lands (issue 2945).
local SETTLE_SECONDS = 10
local function settle(player: Player)
	local deadline = os.clock() + SETTLE_SECONDS
	local state = states[player]
	while state ~= nil and state.writing and os.clock() < deadline do
		task.wait(0.2)
		state = states[player]
	end
	flush(player, true)
end

local function stop(player: Player)
	if hides[player.UserId] ~= nil then
		hides[player.UserId] = os.clock() + SupporterRules.HIDE_KEPT
	end
	settle(player)
	states[player] = nil
end

-- The switch or the ring went off: nothing more is shown, and the board goes.
local function clear()
	lastPage = nil
	table.clear(hides)
	ReplicatedStorage:SetAttribute(SupporterRules.ATTRIBUTE, nil)
	for _, player in Players:GetPlayers() do
		player:SetAttribute(SupporterRules.PLACE_ATTRIBUTE, nil)
		player:SetAttribute(SupporterRules.SUPPORTED_ATTRIBUTE, nil)
		player:SetAttribute(SupporterRules.HIDDEN_ATTRIBUTE, nil)
	end
	placeBoard(false)
end

function SupporterService.Init(_services: { [string]: any }) end

function SupporterService.Start()
	NetService.on(
		"RequestSupporterHide",
		{ perSecond = SupporterRules.HIDE_PER_SECOND, burst = 1 },
		onHide
	)
	DataService.onLoaded:Connect(onLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		task.spawn(stop, player)
	end)
	game:BindToClose(function()
		local left = 0
		for player in states do
			left += 1
			task.spawn(function()
				settle(player)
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
		local wasAmounts = amountsOn()
		while true do
			local isOn = on()
			if not isOn then
				if wasOn then
					clear()
				end
				wasOn = false
				task.wait(TICK)
				continue
			end
			if not wasOn then
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save then
						onLoaded(player, save) -- players already in when the switch came on
					end
				end
			end
			wasOn = true
			if amountsOn() ~= wasAmounts then
				-- (supporterAmounts) flipped while players are in: their totals and hides, and the rows with or without
				wasAmounts = not wasAmounts
				for player, state in states do
					keepHidden(player, wasAmounts and state.record.hidden)
					sendTotal(player, state.record)
				end
				publish()
			end
			placeBoard(true)
			for player in states do
				task.spawn(function()
					flush(player, false)
				end)
			end
			for id, untilWhen in hides do
				if os.clock() >= untilWhen then
					hides[id] = nil
				end
			end
			if os.clock() - lastRead >= SupporterRules.READ_SECONDS then
				lastRead = os.clock()
				task.spawn(readTop)
			end
			task.wait(TICK)
		end
	end)
end

return SupporterService
