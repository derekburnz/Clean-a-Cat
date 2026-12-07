--!strict
-- JarService: the tip jar that fills from the workers while the player is away (JarRules, issue 517). When the save
-- loads, the time since save.jarAt fills the jar (save.jarCoins) and the stamp moves to now. While the player is on,
-- the stamp follows them every minute, and once more as the save is released, so online time never counts as away.
-- The coins wait in the jar and show on the Player attribute JarCoins; a tap on the jar (RequestCollectJar) pays them.
-- Behind the LiveFlags switch tipJar.
--
-- (switch jarFill, issue 1870) With it on the jar also takes a tip from each cat the player washes by hand
-- (SpaService.tipped, save.jarTips), shows how full it is on the Player attribute JarFill (0 to 1), and pays only once
-- it is full, with the full jar's bonus (JarRules.payout). The client is told what it paid (JarCollected) for the
-- "+N" over the jar; no toast.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildRules = require(Shared:WaitForChild("BuildRules"))
local JarRules = require(Shared:WaitForChild("JarRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local AwayService = require(script.Parent:WaitForChild("AwayService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local STAMP_SECONDS = 60

local JarService = {}

-- Hired workers who fill the jar: none while the workers' switch is off.
local function workersOf(save: any): number
	if not LiveFlags.isOn(WorkerRules.FLAG) or type(save.workers) ~= "table" then
		return 0
	end
	local count = 0
	for _, id in WorkerRules.IDS do
		if type(save.workers[id]) == "table" then
			count += 1
		end
	end
	return count
end

local function fillOn(): boolean
	return LiveFlags.isOn(JarRules.FLAG) and LiveFlags.isOn(JarRules.FILL_FLAG)
end

local function show(player: Player, save: any)
	if fillOn() then
		local tips = JarRules.cleanTips(save.jarTips)
		local coins = math.floor(save.jarCoins) + tips.coins
		player:SetAttribute(JarRules.ATTRIBUTE, if coins > 0 then coins else nil)
		player:SetAttribute(JarRules.FILL_ATTRIBUTE, JarRules.share(tips, save.jarCoins))
		return
	end
	player:SetAttribute(
		JarRules.ATTRIBUTE,
		if LiveFlags.isOn(JarRules.FLAG) and save.jarCoins > 0 then save.jarCoins else nil
	)
	player:SetAttribute(JarRules.FILL_ATTRIBUTE, nil)
end

-- Fills the jar for the time since its stamp and stamps it now. Returns the coins that came in.
local function fill(player: Player, save: any): number
	local now = os.time()
	local hours, times = BuildRules.jar(save.stations, LiveFlags.isOn)
	local before = save.jarCoins
	save.jarCoins = JarRules.fill(save.jarCoins, save.jarAt, now, workersOf(save), hours, times)
	save.jarAt = now
	show(player, save)
	return if type(before) == "number" then save.jarCoins - before else save.jarCoins
end

local function nearJar(player: Player): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	return ((root :: BasePart).Position - SpaLayout.spot("SpotTipJar", player).Position).Magnitude
		<= JarRules.SERVER_REACH
end

local function onCollect(player: Player)
	if not LiveFlags.isOn(JarRules.FLAG) then
		return
	end
	local save = DataService.get(player)
	if save == nil or not nearJar(player) then
		return
	end
	if fillOn() then
		-- only a full jar pays: its tips, the full jar's bonus and what the helpers left
		local paid, bonus = JarRules.payout(JarRules.cleanTips(save.jarTips), save.jarCoins)
		if not (paid > 0) then
			return
		end
		save.jarCoins = 0
		save.jarTips = nil
		save.coins += paid
		show(player, save)
		WalletService.show(player)
		NetService.fire(player, "JarCollected", paid, bonus)
		Telemetry.economy(
			player,
			"coins",
			"source",
			paid,
			save.coins,
			"Gameplay",
			if bonus > 0 then "tip_jar_full" else "tip_jar"
		)
		return
	end
	local coins = math.floor(save.jarCoins)
	if not (coins > 0) then
		return
	end
	save.jarCoins = 0
	save.coins += coins
	show(player, save)
	WalletService.show(player)
	NetService.notice(player, `Your helpers left {coins} coins in the tip jar`)
	Telemetry.economy(player, "coins", "source", coins, save.coins, "Gameplay", "tip_jar")
end

function JarService.Init(_services: { [string]: any }) end

function JarService.Start()
	NetService.on("RequestCollectJar", { perSecond = 1, burst = 2 }, onCollect)
	DataService.onLoaded:Connect(function(player: Player, save)
		if LiveFlags.isOn(JarRules.FLAG) then
			-- (switch awayCoins, issue 1568) what the helpers put in the jar while away is part of the join's total
			AwayService.add(player, fill(player, save))
		end
	end)
	-- the last stamp, as the player leaves: from here on they are away
	DataService.beforeRelease(function(_player: Player, save)
		if LiveFlags.isOn(JarRules.FLAG) then
			save.jarAt = os.time()
		end
	end)
	-- (jarFill) a cat washed by hand drops a tip in the jar, until it is full
	SpaService.tipped:Connect(function(player: Player, tip: number)
		if not fillOn() or type(tip) ~= "number" then
			return
		end
		local save = DataService.get(player)
		if save == nil then
			return
		end
		local tips = JarRules.addTip(JarRules.cleanTips(save.jarTips), tip)
		save.jarTips = if tips.count > 0 then tips else nil
		show(player, save)
	end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. JarRules.FILL_FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save then
					show(player, save)
				end
			end
		end)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. JarRules.FLAG)
		:Connect(function()
			for _, player in Players:GetPlayers() do
				local save = DataService.get(player)
				if save then
					-- switched on: start the stamp from now, so no time from before counts as away
					if LiveFlags.isOn(JarRules.FLAG) then
						save.jarAt = os.time()
					end
					show(player, save)
				end
			end
		end)
	task.spawn(function()
		while true do
			task.wait(STAMP_SECONDS)
			if LiveFlags.isOn(JarRules.FLAG) then
				for _, player in Players:GetPlayers() do
					local save = DataService.get(player)
					if save then
						save.jarAt = os.time()
					end
				end
			end
		end
	end)
end

return JarService
