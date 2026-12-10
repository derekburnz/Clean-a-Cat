--!strict
-- WindowService: the display window. Strays that SpaService cleaned live here for good (save.residents, up to
-- WindowRules.CUSHIONS) and tip coins while the player is online and, up to the 1 hour jar, while away. The
-- client only draws what the server sends (Residents, WindowTips). Behind the LiveFlags switch `strays`.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AwayRules = require(Shared:WaitForChild("AwayRules"))
local CatRules = require(Shared:WaitForChild("CatRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local SaveKeep = require(Shared:WaitForChild("SaveKeep"))
local WindowRules = require(Shared:WaitForChild("WindowRules"))

local AwayService = require(script.Parent:WaitForChild("AwayService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local IndexService = require(script.Parent:WaitForChild("IndexService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local WalletService = require(script.Parent:WaitForChild("WalletService"))

local FLAG = "strays"

local WindowService = {}

local function isCat(name: string): boolean
	return CatRules.rarityOf(name) ~= nil
end

-- (saveKeep) A window cat this server does not know: a newer server moved it in.
local function isStranger(entry: unknown): boolean
	return WindowRules.isStranger(entry, isCat)
end

-- The player's window cats, checked: only well formed entries count, up to the cushions.
function WindowService.residents(player: Player): { WindowRules.Resident }
	local save = DataService.get(player)
	return if save then WindowRules.validResidents(save.residents, isCat) else {}
end

-- Tells the client which cats sit in the window, in order.
function WindowService.send(player: Player)
	local list = {}
	for _, resident in WindowService.residents(player) do
		table.insert(list, { cat = resident.cat, bow = resident.bow })
	end
	NetService.fire(player, "Residents", list)
end

-- Moves a cleaned stray into the window. False when the window is full or the save is not loaded.
function WindowService.addResident(player: Player, cat: string, bow: string?): boolean
	local save = DataService.get(player)
	if save == nil or not isCat(cat) then
		return false
	end
	-- Rewrite the list from its checked entries, so a broken entry never sits between real cats.
	local residents = WindowRules.validResidents(save.residents, isCat)
	-- (saveKeep) cats this server does not know keep their cushions: they are not shown or paid for here, they
	-- count toward a full window, and they go back in the list after the cats this server knows.
	local keep = LiveFlags.isOn(SaveKeep.FLAG)
	local strangers = if keep then #SaveKeep.strangersIn(save.residents, isStranger) else 0
	if #residents + strangers >= WindowRules.CUSHIONS then
		return false
	end
	table.insert(residents, { cat = cat, bow = bow, since = os.time() })
	save.residents = if keep
		then SaveKeep.addBack(residents, save.residents, isStranger)
		else residents
	WindowService.send(player)
	IndexService.stamp(player, cat, "resident")
	return true
end

local function pay(player: Player, coins: number)
	local save = DataService.get(player)
	if save == nil or coins <= 0 then
		return
	end
	save.coins += coins
	WalletService.show(player)
	NetService.fire(player, "WindowTips", coins, save.coins)
end

-- Tips saved in the jar while the player was away, paid once as the save loads.
local function onLoaded(player: Player, _save: any)
	if not LiveFlags.isOn(FLAG) then
		return
	end
	WindowService.send(player)
	local count = #WindowService.residents(player)
	-- DataService stamps lastSeen as the save loads (so a server that stops without releasing it cannot pay this jar
	-- twice); the leave time is what it loaded with (issue 2785: reading save.lastSeen raced that stamp)
	local away = os.time() - (DataService.lastSeenAtLoad(player) or os.time())
	local coins = WindowRules.tips(count, away, true)
	if coins > 0 then
		pay(player, coins)
		-- (switch awayCoins, issue 1568) the line by the coin pill says it, with the helpers' part; no bubble as well
		if LiveFlags.isOn(AwayRules.FLAG) then
			AwayService.add(player, coins)
		else
			NetService.notice(player, `Your window cats saved you {coins} coins`)
		end
	end
end

function WindowService.Init(_services: { [string]: any }) end

function WindowService.Start()
	DataService.onLoaded:Connect(onLoaded)
	ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. FLAG)
		:Connect(function()
			if LiveFlags.isOn(FLAG) then
				for _, player in Players:GetPlayers() do
					WindowService.send(player)
				end
			end
		end)
	-- Online tips: every TIP_SECONDS each window cat tips.
	task.spawn(function()
		while true do
			task.wait(WindowRules.TIP_SECONDS)
			if LiveFlags.isOn(FLAG) then
				for _, player in Players:GetPlayers() do
					local count = #WindowService.residents(player)
					pay(player, WindowRules.tips(count, WindowRules.TIP_SECONDS, false))
				end
			end
		end
	end)
end

return WindowService
