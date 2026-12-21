--!strict
-- ResetService: "Reset my game" (ResetRules, issue 1037), behind the switch resetSave. On each join it works out
-- whether the player may reset (the dev game, Studio, or the group's owner) and shows it as the Player attribute
-- CanResetSave for Settings. RequestResetSave (no arguments, once in 5 seconds) checks the switch, the save and that
-- again, then hands DataService a new save to store as it lets go of this one and kicks the player with the rejoin
-- line; the rejoin starts at the opening. Nothing here takes a value from the client. (starterAfterReset, issue 2780)
-- The fresh save is marked StarterRules.RESET_ASK, so StarterService knows it came from a reset.
-- (resetAnyone, issue 3783) while that switch is on every player may reset (ResetRules.may); the request is the same.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GiftRules = require(Shared:WaitForChild("GiftRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local PlainWordsRules = require(Shared:WaitForChild("PlainWordsRules"))
local Products = require(Shared:WaitForChild("Products"))
local ResetRules = require(Shared:WaitForChild("ResetRules"))
local StarterRules = require(Shared:WaitForChild("StarterRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ResetService = {}

local mayReset: { [Player]: boolean } = {}

-- Whether `player` may reset now: who they are (mayReset) and the two switches (ResetRules.may).
local function may(player: Player): boolean
	return ResetRules.may(
		mayReset[player] == true,
		LiveFlags.isOn(ResetRules.FLAG),
		LiveFlags.isOn(ResetRules.ANYONE_FLAG)
	)
end

local function check(player: Player)
	local rank = 0
	if not RunService:IsStudio() and game.GameId ~= Products.DEV_GAME_ID then
		local ok, result = pcall(function()
			return player:GetRankInGroup(GiftRules.GROUP_ID)
		end)
		rank = if ok and type(result) == "number" then result else 0
	end
	local allowed =
		ResetRules.allowed(game.GameId, Products.DEV_GAME_ID, RunService:IsStudio(), rank)
	if player.Parent ~= Players then
		return
	end
	mayReset[player] = allowed
	player:SetAttribute(ResetRules.ATTRIBUTE, may(player))
end

local function onReset(player: Player)
	if not may(player) then
		return
	end
	local save = DataService.get(player)
	if save == nil then
		return
	end
	local fresh = ResetRules.fresh(save, os.time())
	if LiveFlags.isOn(StarterRules.RESET_FLAG) then
		-- (starterAfterReset, issue 2780) the fresh save's offer clock is 0, so the rejoin stamps a new 72 hours
		fresh.asks[StarterRules.RESET_ASK] = true
	end
	if not DataService.replaceOnRelease(player, fresh, ResetRules.keep) then
		NetService.notice(player, "Can't reset right now. Try again in a minute.", "warning")
		return
	end
	Telemetry.event(player, "save_reset", Telemetry.sessionSeconds(player) // 60)
	player:Kick(PlainWordsRules.now(ResetRules.KICK_TEXT))
end

function ResetService.Init(_services: { [string]: any }) end

function ResetService.Start()
	NetService.on(ResetRules.REMOTE, { perSecond = 0.2, burst = 1 }, onReset)
	Players.PlayerAdded:Connect(check)
	for _, player in Players:GetPlayers() do
		task.spawn(check, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		mayReset[player] = nil
	end)
	for _, flag in { ResetRules.FLAG, ResetRules.ANYONE_FLAG } do
		ReplicatedStorage:GetAttributeChangedSignal(LiveFlags.ATTRIBUTE_PREFIX .. flag)
			:Connect(function()
				for player in mayReset do
					player:SetAttribute(ResetRules.ATTRIBUTE, may(player))
				end
			end)
	end
end

return ResetService
