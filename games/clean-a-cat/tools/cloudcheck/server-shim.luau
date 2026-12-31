--!nocheck
-- server-shim (issue 4457): the server half of the fake Roblox, on top of world-shim.luau and ui-shim.luau. With it the
-- game's own services run together as Main.server starts them, with as many players as a check lets in:
--   - RunService says server, no layout is worked out, and Raycast finds nothing (a ray against every part of six spas
--     is most of a run's time; the services that ask fall back as they do on a miss)
--   - a remote's FireServer and FireClient arrive after LAG seconds with their tables copied, as over a network
--   - DataStores, MemoryStores and messages work and keep what is written, for the run. A write Roblox would refuse
--     (a function, an Instance, NaN, a table with both a list and named keys) raises here too, so a save that could
--     never be stored fails a check
--   - Random.new() and math.random follow one seed, so a run is the same every time
-- Nothing here is loaded by the UI gate or the client checks.
--
--   local Server = loadserver(UIShim, seed)
--   Server.join(name, userId) -> player          Server.leave(player)
--   Server.send(player, remoteName, ...)          as that player's device calling FireServer
--   Server.onEvent[player] = fn(remoteName, ...)  what that player's device gets
--   Server.store(name)                            a DataStore's data, key to value
--   Server.boards()                               sorted reads of ordered stores and JSON work (off unless a play asks:
--                                                 every other play sees empty leaderboards), read JSON back with
--                                                 Server.decoded(text)
--   Server.close(name)                            runs what service `name` gave BindToClose, back when it returns
--   Server.boot() -> { [name]: service }          loads, Inits and Starts every service in Main.server's order
local UIShim, seed = ...
local World = UIShim.world
local I = World.internals
local state, methods = I.state, I.methods
local env = I.env
local classMethods, eventNames, eventOf, fire = UIShim.classMethods, UIShim.eventNames, UIShim.eventOf, UIShim.fire
local task = env.task

local LAG = 0.05

local Server = { onEvent = {}, kicks = {}, telemetry = {} }

UIShim.headless = true

local function classOf(instance)
	return state[instance].ClassName
end

------------------------------------------------------------------------------------------------------------------
-- One seed for everything

do
	local Random = env.Random
	local new = Random.new
	local made = 0
	Random.new = function(own)
		if own == nil then
			made += 1
			own = 7919 * made + 104729 * seed
		end
		return new(own)
	end
	math.randomseed(seed)
end

------------------------------------------------------------------------------------------------------------------
-- The server's side of RunService, Players and remotes

classMethods.IsClient.fn = function()
	return false
end
classMethods.IsServer.fn = function()
	return true
end
methods.Raycast = function()
	return nil
end

env.game.PlaceId = 1
env.game.JobId = "server-1"

local Players = World.service("Players")
classMethods.GetPlayers.fn = function(self)
	local list = {}
	for _, child in state[self].children do
		if classOf(child) == "Player" then
			table.insert(list, child)
		end
	end
	return list
end
classMethods.GetPlayerByUserId.fn = function(self, userId)
	for _, child in state[self].children do
		if classOf(child) == "Player" and state[child].props.UserId == userId then
			return child
		end
	end
	return nil
end
I.setParent(UIShim.player, nil) -- the tester's own device: no such player on a server

-- A remote's arguments arrive as copies: a table changed after the call must not change on the other side.
local function copy(value)
	if type(value) ~= "table" or getmetatable(value) ~= nil or state[value] ~= nil then
		return value
	end
	local out = {}
	for key, item in value do
		out[copy(key)] = copy(item)
	end
	return out
end
local function copyAll(...)
	local args = table.pack(...)
	for index = 1, args.n do
		args[index] = copy(args[index])
	end
	return args
end

function methods.FireClient(self, player, ...)
	assert(player ~= nil and classOf(player) == "Player", "FireClient: the first argument is not a player")
	local args, name = copyAll(...), state[self].Name
	task.delay(LAG, function()
		local fn = Server.onEvent[player]
		if fn and state[player].Parent == Players then
			fn(name, table.unpack(args, 1, args.n))
		end
	end)
end
function methods.FireAllClients(self, ...)
	for _, player in classMethods.GetPlayers.fn(Players) do
		methods.FireClient(self, player, ...)
	end
end

function Server.send(player, name, ...)
	local args = copyAll(...)
	local folder = I.findChild(World.service("ReplicatedStorage"), "Remotes")
	local remote = folder and I.findChild(folder, name)
	assert(remote, "server-shim: the server made no remote " .. tostring(name))
	task.delay(LAG, function()
		if state[player].Parent == Players then
			fire(eventOf(remote, "OnServerEvent"), player, table.unpack(args, 1, args.n))
		end
	end)
end

local function character(player)
	local model = env.Instance.new("Model")
	model.Name = player.Name
	local root = env.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = env.Vector3.new(2, 2, 1)
	root.Anchored = true
	root.CFrame = env.CFrame.new(0, 3, 0)
	root.Parent = model
	local humanoid = env.Instance.new("Humanoid")
	humanoid.HipHeight = 2
	humanoid.Health = 100
	humanoid.Parent = model
	model.PrimaryPart = root
	model.Parent = env.workspace
	player.Character = model
	return model
end

Server.members = {} -- player -> true: what Roblox answers about the game's group
-- `member`: Roblox says they are in the group from the start (Server.members).
function Server.join(name, userId, member)
	local player = env.Instance.new("Player")
	player.Name = name
	player.DisplayName = name
	player.UserId = userId
	player.AccountAge = 100
	player.CameraMaxZoomDistance = 128
	player.CameraMinZoomDistance = 0.5
	player.MembershipType = env.Enum.MembershipType.None
	player.LocaleId = "en-us"
	Server.members[player] = member
	I.setParent(player, Players)
	fire(eventOf(Players, "PlayerAdded"), player)
	fire(eventOf(player, "CharacterAdded"), character(player))
	return player
end

-- `late`: the handlers run with the player already out of Players, as Roblox's deferred signals do.
local leaving = setmetatable({}, { __mode = "k" })
function Server.leave(player, late)
	leaving[player] = true
	if late then
		I.setParent(player, nil)
	end
	fire(eventOf(Players, "PlayerRemoving"), player)
	I.setParent(player, nil)
	local model = player.Character
	if model then
		model:Destroy()
	end
	player.Character = nil
	Server.onEvent[player] = nil
end

function methods.Kick(self, why)
	if not leaving[self] then -- ending the save of a player on the way out sends them off too: nobody sees that
		table.insert(Server.kicks, { player = self, why = why })
	end
end

------------------------------------------------------------------------------------------------------------------
-- Stores

-- What Roblox refuses to store, as a path and a reason, or nil.
local function refused(value, path)
	local kind = type(value)
	if kind == "number" then
		return if value ~= value or value == math.huge or value == -math.huge then `{path} is {value}` else nil
	elseif kind == "string" or kind == "boolean" or kind == "nil" then
		return nil
	elseif kind ~= "table" or getmetatable(value) ~= nil or state[value] ~= nil then
		return `{path} is a {env.typeof(value)}`
	end
	local listed, named = 0, 0
	for key, item in value do
		if type(key) == "number" then
			listed += 1
		elseif type(key) == "string" then
			named += 1
		else
			return `{path} has a {type(key)} as a key`
		end
		local why = refused(item, `{path}.{key}`)
		if why then
			return why
		end
	end
	if listed > 0 and named > 0 then
		return `{path} has both numbered and named keys`
	elseif listed ~= #value then
		return `{path} is a list with gaps`
	end
	return nil
end
Server.refused = refused

local stores = {}
local function dataOf(name)
	stores[name] = stores[name] or {}
	return stores[name]
end
Server.store = dataOf

local function keep(name, key, value)
	local why = refused(value, "")
	if why then
		error(`DataStore {name}, key {key}: Roblox would refuse this write: {why}`, 0)
	end
	dataOf(name)[key] = copy(value)
end

local function pages(items)
	return {
		IsFinished = true,
		GetCurrentPage = function()
			return items
		end,
		AdvanceToNextPageAsync = function() end,
	}
end

local function keyInfo()
	return {
		CreatedTime = env.os.time() * 1000,
		UpdatedTime = env.os.time() * 1000,
		Version = "1",
		GetMetadata = function()
			return {}
		end,
		GetUserIds = function()
			return {}
		end,
	}
end

local boards = false
local encoded, texts = {}, 0
function Server.boards()
	boards = true
	methods.JSONEncode = function(_, value)
		texts += 1
		local text = `json{texts}`
		encoded[text] = copy(value)
		return text
	end
end
function Server.decoded(text)
	return encoded[text]
end
function methods.GetUserInfosByUserIdsAsync(_, ids)
	local infos = {}
	for _, id in ids do
		table.insert(infos, { Id = id, DisplayName = `User{id}` })
	end
	return infos
end

local function storeOf(name)
	local store = {}
	function store.GetAsync(_, key)
		return copy(dataOf(name)[key]), keyInfo()
	end
	function store.SetAsync(_, key, value)
		keep(name, key, value)
	end
	function store.UpdateAsync(_, key, change)
		local value = change(copy(dataOf(name)[key]), keyInfo())
		if value ~= nil then
			keep(name, key, value)
		end
		return copy(dataOf(name)[key]), keyInfo()
	end
	function store.RemoveAsync(_, key)
		local old = dataOf(name)[key]
		dataOf(name)[key] = nil
		return old
	end
	function store.IncrementAsync(_, key, by)
		keep(name, key, (dataOf(name)[key] or 0) + (by or 1))
		return dataOf(name)[key]
	end
	function store.GetSortedAsync(_, ascending, size)
		local items = {}
		if boards then
			for key, value in dataOf(name) do
				table.insert(items, { key = key, value = value })
			end
			table.sort(items, function(a, b)
				if ascending then
					return a.value < b.value
				end
				return a.value > b.value
			end)
			while #items > size do
				table.remove(items)
			end
		end
		return pages(items)
	end
	function store.ListKeysAsync()
		return pages({})
	end
	function store.GetRangeAsync()
		return {}
	end
	return store
end

function methods.GetDataStore(_, name)
	return storeOf(name)
end
function methods.GetOrderedDataStore(_, name)
	return storeOf("ordered " .. name)
end
function methods.GetSortedMap(_, name)
	return storeOf("map " .. name)
end
function methods.GetRequestBudgetForRequestType()
	return 100
end
function methods.SubscribeAsync()
	return { Connected = true, Disconnect = function() end }
end
function methods.PublishAsync() end

local closers = {}
function methods.BindToClose(_, fn)
	table.insert(closers, fn)
end
function Server.close(name)
	for _, fn in closers do
		if string.find(debug.info(fn, "s"), name, 1, true) then
			fn()
		end
	end
end
function methods.SetExperimentalFeatures() end

------------------------------------------------------------------------------------------------------------------
-- What else a service asks Roblox at start or for a player

for _, name in
	{
		"PromptProductPurchaseFinished",
		"PromptGamePassPurchaseFinished",
		"PromptBulkPurchaseFinished",
		"PromptPurchaseFinished",
		"PromptSubscriptionPurchaseFinished",
		"PromptSetFavoriteCompleted",
		"OptInPromptClosed",
		"MouseClick",
		"RightMouseClick",
		"MouseHoverEnter",
		"MouseHoverLeave",
	}
do
	eventNames[name] = true
end

local function note(name, value, player, fields)
	table.insert(Server.telemetry, { name = name, value = value, player = player, fields = fields })
end
function methods.LogCustomEvent(_, player, name, value, fields)
	note(name, value, player, fields)
end
function methods.LogFunnelStepEvent(_, player, funnel, session, step, _stepName, fields)
	note(`{funnel}:{step}`, session, player, fields)
end
function methods.LogOnboardingFunnelStepEvent(_, _player, step)
	note(`onboarding:{step}`)
end
function methods.LogEconomyEvent(_, player, _flow, _currency, amount, _balance, _kind, sku)
	note(`economy:{sku}`, amount, player)
end
Server.prompts = {} -- every purchase prompt a service asked Roblox for: { player, what ("product" or "pass"), id }
classMethods.PromptProductPurchase.fn = function(_, player, id)
	table.insert(Server.prompts, { player = player, what = "product", id = id })
end
classMethods.PromptGamePassPurchase.fn = function(_, player, id)
	table.insert(Server.prompts, { player = player, what = "pass", id = id })
end
function methods.GetProductInfoAsync()
	return { PriceInRobux = 99, IsForSale = true }
end
methods.GetProductInfo = methods.GetProductInfoAsync
function methods.GetPolicyInfoForPlayerAsync()
	return {
		ArePaidRandomItemsRestricted = false,
		AllowedExternalLinkReferences = {},
		IsPaidItemTradingAllowed = true,
		IsSubjectToChinaPolicies = false,
	}
end
local function no()
	return false
end
methods.UserHasBadgeAsync = no
function methods.IsInGroupAsync(player)
	return Server.members[player] == true
end
methods.IsFriendsWithAsync = no
function methods.AwardBadgeAsync()
	return true
end
function methods.GetGroupsAsync()
	return {}
end
function methods.GetJoinData()
	return {}
end
function methods.RequestStreamAroundAsync() end
function methods.GetPartBoundsInBox()
	return {}
end
function methods.JSONDecode()
	return {}
end
function methods.GetSecret()
	return "key"
end
function methods.RequestAsync()
	return { Success = true, StatusCode = 200, Body = "{}" }
end
function methods.FilterStringAsync(_, text)
	return {
		GetNonChatStringForBroadcastAsync = function()
			return text
		end,
	}
end

------------------------------------------------------------------------------------------------------------------

-- LiveFlagService stays out: it reads the switches from the store and would undo the ones the check set.
function Server.boot()
	local folder = env.game:GetService("ServerScriptService").Server.Services
	local services, order = {}, {}
	for _, module in folder:GetChildren() do
		if module:IsA("ModuleScript") and module.Name ~= "LiveFlagService" then
			services[module.Name] = UIShim.require("ServerScriptService.Server.Services." .. module.Name)
			table.insert(order, module.Name)
		end
	end
	for _, name in order do
		if services[name].Init then
			services[name].Init(services)
		end
	end
	for _, name in order do
		if services[name].Start then
			task.spawn(services[name].Start)
		end
	end
	return services
end

return Server
