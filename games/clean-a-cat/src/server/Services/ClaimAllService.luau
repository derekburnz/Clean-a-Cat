--!strict
-- ClaimAllService: one Claim all for places where several rewards wait (ClaimAllRules, issue 2549, switch claimAll).
-- The client sends RequestClaimAll with what to claim (one of ClaimAllRules.KINDS) and nothing else. That place's
-- service pays every reward that is ready on the save, each with the same checks as its single claim (its own
-- switches, the save's own clock, points or stamps, never twice), into one haul; this sends one notice naming them
-- all, which the client shows as one big reward pop. Nothing opens by itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClaimAllRules = require(Shared:WaitForChild("ClaimAllRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local NetService = require(script.Parent:WaitForChild("NetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ClaimAllService = {}

-- Each kind's service, required when first asked so no service loads another out of order.
local SERVICES: { [string]: string } = {
	playGifts = "PlayGiftService",
	achievements = "AchievementService",
	index = "IndexService",
	catPass = "CatPassService",
}

local function onClaimAll(player: Player, rawKind: unknown, ...: unknown)
	if select("#", ...) > 0 or not LiveFlags.isOn(ClaimAllRules.FLAG) then
		return
	end
	local kind = ClaimAllRules.kind(rawKind)
	if kind == nil then
		return
	end
	local service = require(script.Parent:WaitForChild(SERVICES[kind])) :: any
	local haul = ClaimAllRules.haul()
	service.claimAll(player, haul)
	local text = ClaimAllRules.summary(haul)
	if text then
		NetService.notice(player, text, "info", "Gift")
		Telemetry.event(player, "claim_all", haul.count, { kind })
	end
end

function ClaimAllService.Init(_services: { [string]: any }) end

function ClaimAllService.Start()
	NetService.on(ClaimAllRules.REMOTE, { perSecond = 1, burst = 2 }, onClaimAll)
end

return ClaimAllService
