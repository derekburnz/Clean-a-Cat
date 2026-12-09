--!strict
-- PlusService: the server side of the Roblox Plus perks card (issue 2531, PlusRules), behind the switch plusPerks, off
-- by default.
--
--   RequestPlusPrompt ()   opens Roblox's own Plus prompt (MarketplaceService:PromptRobloxSubscriptionPurchase) while
--                          the switch is on, the player is not a member already and PlusRules.PROMPT_SECONDS have
--                          passed since their last prompt. Nothing else opens it.
--   PlusService.isMember(player)   true while the switch is on and Roblox says the player has Plus
--
-- Membership comes only from Roblox (Player.HasRobloxSubscription), read on join and whenever it changes (a player
-- who subscribes through the prompt gets the perks at once). The server sets PlusRules.ATTRIBUTE for the card, the
-- recap line and every device's chat tag; the client never says who is a member. The property and the prompt are new
-- in the engine, so both are reached through pcall: where they are missing nobody is a member and no prompt opens.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlusRules = require(Shared:WaitForChild("PlusRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))

local PlusService = {}

local lastPrompt: { [Player]: number } = {}
local watched: { [Player]: RBXScriptConnection } = {}

local function on(): boolean
	return LiveFlags.isOn(PlusRules.FLAG)
end

-- What Roblox says: true only when the property reads true.
local function hasPlus(player: Player): boolean
	local ok, value = pcall(function(): any
		return (player :: any).HasRobloxSubscription
	end)
	return ok and value == true
end

function PlusService.isMember(player: Player): boolean
	return on() and hasPlus(player)
end

local function show(player: Player)
	local value = if PlusService.isMember(player) then true else nil
	if player:GetAttribute(PlusRules.ATTRIBUTE) ~= value then
		player:SetAttribute(PlusRules.ATTRIBUTE, value)
	end
end

local function showAll()
	for _, player in Players:GetPlayers() do
		show(player)
	end
end

local function join(player: Player)
	local ok, signal = pcall(function(): any
		return player:GetPropertyChangedSignal("HasRobloxSubscription" :: any)
	end)
	local existing: RBXScriptConnection? = watched[player]
	if ok and typeof(signal) == "RBXScriptSignal" and existing == nil then
		watched[player] = signal:Connect(function()
			show(player)
		end)
	end
	show(player)
end

local function onRequest(player: Player)
	local clock = os.clock()
	if not PlusRules.mayPrompt(on(), hasPlus(player), lastPrompt[player], clock) then
		return
	end
	lastPrompt[player] = clock
	local ok, err = pcall(function()
		(MarketplaceService :: any):PromptRobloxSubscriptionPurchase(player)
	end)
	if not ok then
		warn(`PlusService: the Plus prompt did not open ({err})`)
	end
end

function PlusService.Init(_services: { [string]: any }) end

function PlusService.Start()
	NetService.on(
		PlusRules.REMOTE,
		{ perSecond = PlusRules.REQUEST_PER_SECOND, burst = 1 },
		onRequest
	)
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. PlusRules.FLAG)
		:Connect(showAll)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastPrompt[player] = nil
		local connection = watched[player]
		if connection then
			connection:Disconnect()
			watched[player] = nil
		end
	end)
end

return PlusService
