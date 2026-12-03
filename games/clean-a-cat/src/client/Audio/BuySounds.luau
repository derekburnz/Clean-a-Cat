--!strict
-- BuySounds: spending coins and a refused ask each get one soft sound (issue 1547, found in the first minute audio
-- check, issue 1449; switch buySound, off by default). Only listens, as the rest of Audio does:
--   the player's Wallet attribute going down is a buy the server accepted: coinSpend (the coin pop, lower);
--   a "warning" Notice from the server is an ask it refused ("Can't build that yet"): notYet (the close pop, lower).
-- Both are files we already own, pitched down, so nothing new is uploaded.
--
--   BuySounds.spent(last, value) -> boolean   pure: whether a Wallet change from `last` to `value` is a spend
--   BuySounds.start(isOn)                     binds once; isOn() is read at play time, so the off switch is instant
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(script.Parent)

local BuySounds = {}

BuySounds.FLAG = "buySound"
BuySounds.SPEND_CUE = "coinSpend"
BuySounds.REFUSED_CUE = "notYet"

function BuySounds.spent(last: number?, value: number): boolean
	return last ~= nil and value < last
end

local started = false

function BuySounds.start(isOn: () -> boolean)
	if started then
		return
	end
	started = true
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Remotes = require(Shared:WaitForChild("Remotes")) :: any
	local Wallet = require(Shared:WaitForChild("Wallet")) :: any
	local player = Players.LocalPlayer
	local last: number? = nil
	local function take()
		local raw = player:GetAttribute(Wallet.ATTRIBUTE)
		if type(raw) ~= "number" or raw ~= raw then
			return
		end
		local value: number = raw
		if BuySounds.spent(last, value) and isOn() then
			Audio.play(BuySounds.SPEND_CUE)
		end
		last = value
	end
	player:GetAttributeChangedSignal(Wallet.ATTRIBUTE):Connect(take)
	take()
	Remotes.event("Notice").OnClientEvent:Connect(function(kind: unknown)
		if kind == "warning" and isOn() then
			Audio.play(BuySounds.REFUSED_CUE)
		end
	end)
end

return BuySounds
