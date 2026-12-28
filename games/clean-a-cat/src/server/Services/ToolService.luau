--!strict
-- ToolService: the Tools board. A player standing at the board buys a tool once with coins and keeps it in the
-- save (save.tools). The server checks the switch, the price, ownership and the distance to the board; the
-- client only asks. Each owned tool shows as the Player attribute Tool_<id> = true, which the scrub reads.
-- Behind the LiveFlags switch `toolsBoard`. The board also sells the next bow tier (BowRules, issue 508), behind
-- `bowTiers` as well; the tier in use shows as the Player attribute BowTier.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BowRules = require(Shared:WaitForChild("BowRules"))
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local ToolRules = require(Shared:WaitForChild("ToolRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local FLAG = "toolsBoard"

local ToolService = {}

local function showOwned(player: Player, tools: { [string]: boolean })
	for _, id in ToolRules.IDS do
		player:SetAttribute(ToolRules.ATTRIBUTE_PREFIX .. id, if tools[id] then true else nil)
	end
	-- (switch toolLevels, issue 2915) each hand tool's level, 1 to 3, for the tool model's look (issue 2916); none
	-- while the switch is off
	local levels = LiveFlags.isOn(ToolRules.LEVELS_FLAG)
	local function owns(id: string): boolean
		return tools[id] == true
	end
	for _, kind in ToolRules.KINDS do
		local shown = levels and ToolRules.kindOn(kind, LiveFlags.isOn)
		player:SetAttribute(
			ToolRules.LEVEL_ATTRIBUTE_PREFIX .. kind,
			if shown then ToolRules.level(kind, owns, LiveFlags.isOn) else nil
		)
	end
end

local function showAll()
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save then
			showOwned(player, save.tools)
		end
	end
end

local function nearBoard(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	local offset = (root :: BasePart).Position - SpaLayout.spot("Tools", player).Position
	return offset.Magnitude <= ToolRules.SERVER_REACH
end

-- Near the board, or anywhere with the Build window (switch buildWindow, issue 751); every other check stays.
local function inReach(player: Player): boolean
	return LiveFlags.isOn(BuildRules.WINDOW_FLAG) or nearBoard(player)
end

local function onBuy(player: Player, rawId: unknown)
	-- (toolLevels) canBuy below also checks the order: level 3 needs level 2
	if not LiveFlags.isOn(FLAG) then
		return
	end
	local id = Guard.oneOf(rawId, ToolRules.offered(LiveFlags.isOn)) -- a tool whose switch is off is refused
	local save = DataService.get(player)
	if id == nil or save == nil or not inReach(player) then
		return
	end
	local ok, reason = ToolRules.canBuy(save, id, LiveFlags.isOn)
	if not ok then
		NetService.notice(player, reason or "Can't buy that yet", "warning")
		return
	end
	local spent = ToolRules.buy(save, id, LiveFlags.isOn)
	if spent <= 0 then
		return
	end
	WalletService.show(player)
	showOwned(player, save.tools)
	NetService.done(player, `{ToolRules.TOOLS[id].name} is yours`) -- (quietNotices) the shop row turns to Owned
	Telemetry.economy(player, "coins", "sink", spent, save.coins, "Shop", id)
	Telemetry.onboarding(player, "first_upgrade")
end

local function showBow(player: Player, save: { bows: { [string]: boolean }, bow: string })
	save.bow = BowRules.best(save.bows) -- the tier in use is always the best one bought
	player:SetAttribute(BowRules.ATTRIBUTE, save.bow)
end

local function onBuyBow(player: Player, rawTier: unknown)
	if not (LiveFlags.isOn(FLAG) and LiveFlags.isOn(BowRules.FLAG)) then
		return
	end
	local tier = Guard.oneOf(rawTier, BowRules.TIERS)
	local save = DataService.get(player)
	if tier == nil or save == nil or not inReach(player) then
		return
	end
	local ok, reason = BowRules.canBuy(save, tier, LiveFlags.isOn)
	if not ok then
		NetService.notice(player, reason or "Can't buy that yet", "warning")
		return
	end
	local spent = BowRules.buy(save, tier, LiveFlags.isOn)
	if spent <= 0 then
		return
	end
	WalletService.show(player)
	showBow(player, save)
	NetService.done(player, `The {BowRules.TIER[tier].name} bow is yours`)
	Telemetry.economy(player, "coins", "sink", spent, save.coins, "Shop", `Bow{tier}`)
end

function ToolService.Init(_services: { [string]: any }) end

function ToolService.Start()
	NetService.on("RequestBuyTool", { perSecond = 1, burst = 2 }, onBuy)
	NetService.on("RequestBuyBow", { perSecond = 1, burst = 2 }, onBuyBow)
	DataService.onLoaded:Connect(function(player: Player, save)
		showOwned(player, save.tools)
		showBow(player, save)
	end)
	-- (toolLevels, dryerLevels) the levels come and go with their switches
	for _, flag in { ToolRules.LEVELS_FLAG, ToolRules.DRYER_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(showAll)
	end
	-- Saves that loaded before this service started.
	for _, player in Players:GetPlayers() do
		local save = DataService.get(player)
		if save then
			showOwned(player, save.tools)
			showBow(player, save)
		end
	end
end

return ToolService
