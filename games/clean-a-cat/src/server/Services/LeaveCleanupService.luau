--!strict
-- LeaveCleanupService: destroys a player's replaced characters and, after they leave, their last character and the
-- Player object itself (switch leaveCleanup, issue 1395; LeaveCleanup holds the timings). Roblox only unparents
-- them, so any connection to them kept them in memory for the server's life. A character still in the world is
-- never touched, and a Player waits until DataService has let go of their save. Server only; no remote.
--
-- Studio side (Sync lane, not scripts): Workspace.PlayerCharacterDestroyBehavior can also be set to Enabled in the
-- place file, which makes Roblox destroy characters itself. This service is safe either way: destroying twice does
-- nothing.
--
-- API: none; it runs on its own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaveCleanup = require(Shared:WaitForChild("LeaveCleanup"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local DataService = require(script.Parent:WaitForChild("DataService"))

local LeaveCleanupService = {}

local lastCharacter: { [Player]: Model } = {}

-- Destroys `character` after CHARACTER_SECONDS if it is out of the world and not `player`'s current one then.
local function dropCharacter(player: Player, character: Model)
	task.delay(LeaveCleanup.CHARACTER_SECONDS, function()
		if not LiveFlags.isOn(LeaveCleanup.FLAG) then
			return
		end
		local current = player.Character == character
		if LeaveCleanup.characterGone(character.Parent ~= nil, current) then
			character:Destroy()
		end
	end)
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		local old = lastCharacter[player]
		lastCharacter[player] = character
		if old and old ~= character then
			dropCharacter(player, old)
		end
	end)
	local now = player.Character
	if now then
		lastCharacter[player] = now
	end
end

local function left(player: Player)
	local character = lastCharacter[player] or player.Character
	lastCharacter[player] = nil
	if not LiveFlags.isOn(LeaveCleanup.FLAG) then
		return
	end
	if character then
		task.delay(LeaveCleanup.CHARACTER_SECONDS, function()
			if character.Parent == nil then -- out of the world; one still in it is left alone
				character:Destroy()
			end
		end)
	end
	task.spawn(function()
		local from = os.clock()
		while not LeaveCleanup.playerGone(os.clock() - from, DataService.get(player) ~= nil) do
			task.wait(1)
		end
		if player.Parent == nil then -- out of Players (a rejoin is a new Player object)
			player:Destroy()
		end
	end)
end

function LeaveCleanupService.Init(_services: { [string]: any }) end

function LeaveCleanupService.Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(left)
end

return LeaveCleanupService
