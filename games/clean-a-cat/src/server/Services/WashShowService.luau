--!strict
-- WashShowService: lets every player see the cat another player washes (switch washShow, issue 5237; WashShowRules).
-- Twice a second it looks which cat is in each player's tub (SpaService.tubCat, the server's own record) and writes it
-- on the Player; a player with no cat in the tub has nothing there. The washer's device only says how far the wash is
-- (ReportWashShow): three whole numbers, checked here, taken only while a cat is in that player's tub. The bar and the
-- mud never go back for one cat. Nothing in the game reads it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guard = require(Shared:WaitForChild("Guard"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local WashShowRules = require(Shared:WaitForChild("WashShowRules"))

local NetService = require(script.Parent:WaitForChild("NetService"))
local SpaService = require(script.Parent:WaitForChild("SpaService"))

local WashShowService = {}

local shows: { [Player]: WashShowRules.Show } = {}

local function write(player: Player)
	local show = shows[player]
	-- an unchanged value is not sent again
	player:SetAttribute(WashShowRules.ATTRIBUTE, if show then WashShowRules.pack(show) else nil)
end

-- Brings what is shown in step with the cat in the player's tub now.
local function look(player: Player): WashShowRules.Show?
	local id: number?, asset: string?, dirt: number = nil, nil, 0
	if LiveFlags.isOn(WashShowRules.FLAG) then
		id, asset, dirt = SpaService.tubCat(player)
	end
	local show: WashShowRules.Show? = shows[player]
	if id == nil or asset == nil then
		if show then
			shows[player] = nil
			write(player)
		end
		return nil
	end
	if show and show.id == id then
		return show
	end
	local made: WashShowRules.Show =
		{ id = id :: number, asset = asset :: string, dirt = dirt, done = 0, clean = 0, foam = 0 }
	shows[player] = made
	write(player)
	return made
end

local function onReport(player: Player, rawDone: unknown, rawClean: unknown, rawFoam: unknown)
	local done = Guard.int(rawDone, 0, WashShowRules.DONE)
	local clean = Guard.int(rawClean, 0, WashShowRules.PARTS)
	local foam = Guard.int(rawFoam, 0, WashShowRules.PARTS)
	if done == nil or clean == nil or foam == nil then
		return
	end
	local show = look(player)
	if show == nil then
		return
	end
	show.done = math.max(show.done, done)
	show.clean = math.max(show.clean, clean)
	show.foam = foam
	write(player)
end

function WashShowService.Init(_services: { [string]: any }) end

function WashShowService.Start()
	NetService.on(WashShowRules.REMOTE, { perSecond = 3, burst = 4 }, onReport)
	Players.PlayerRemoving:Connect(function(player: Player)
		shows[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(WashShowRules.EVERY)
			for _, player in Players:GetPlayers() do
				look(player)
			end
		end
	end)
end

return WashShowService
