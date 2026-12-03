--!strict
-- LeaveCleanupService: destroys old characters and Players who left (shared/LeaveCleanup), behind the leaveCleanup
-- switch. The switch is read when each delay ends, so turning it off stops every pending destroy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LeaveCleanup = require(Shared:WaitForChild("LeaveCleanup"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local LeaveCleanupService = {}

local function on(): boolean
	return LiveFlags.isOn(LeaveCleanup.FLAG)
end

local function destroyCharacterLater(player: Player, character: Model)
	task.delay(LeaveCleanup.CHARACTER_SECONDS, function()
		if on() and LeaveCleanup.characterGone(character.Parent, player.Character == character) then
			character:Destroy()
		end
	end)
end

local function watch(player: Player)
	player.CharacterRemoving:Connect(function(character: Model)
		destroyCharacterLater(player, character)
	end)
end

function LeaveCleanupService.Start()
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local character = player.Character
		if character ~= nil then
			destroyCharacterLater(player, character)
		end
		task.delay(LeaveCleanup.PLAYER_SECONDS, function()
			if on() and LeaveCleanup.playerGone(player.Parent) then
				player:Destroy()
			end
		end)
	end)
end

return LeaveCleanupService
