--!strict
-- ReturnGiftService: the come back tomorrow gift (ReturnGiftRules, issue 2055), behind returnGift and pets (crates
-- live in the Pets window). When a save loads on a later UTC day than its first join and has not had the gift, one
-- Bubble Crate goes into save.crates through PetService.give, save.returnGift is set and the player gets a notice.
-- The save is written with the rest of the save; a join whose save failed to load gets nothing until the next one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ReturnGiftRules = require(Shared:WaitForChild("ReturnGiftRules"))

local DataService = require(script.Parent:WaitForChild("DataService"))
local NetService = require(script.Parent:WaitForChild("NetService"))
local PetService = require(script.Parent:WaitForChild("PetService"))
local Telemetry = require(script.Parent:WaitForChild("Telemetry"))

local ReturnGiftService = {}

local function onLoaded(player: Player, save: any)
	local on = LiveFlags.isOn(ReturnGiftRules.FLAG) and LiveFlags.isOn(CrateRules.FLAG)
	-- (returnOwnDay, issue 4450) the save's time zone, known since the first visit; nil counts days in UTC
	local tz = if LiveFlags.isOn(ReturnGiftRules.OWN_DAY_FLAG) then save.quests.tz else nil
	if not ReturnGiftRules.due(on, save.returnGift, save.createdAt, os.time(), tz) then
		return
	end
	if not PetService.give(player, ReturnGiftRules.KIND, ReturnGiftRules.COUNT) then
		return
	end
	save.returnGift = true
	NetService.notice(player, ReturnGiftRules.NOTICE, "info", ReturnGiftRules.ICON)
	Telemetry.event(player, "return_gift", 1)
end

function ReturnGiftService.Init(_services: { [string]: any }) end

function ReturnGiftService.Start()
	DataService.onLoaded:Connect(onLoaded)
end

return ReturnGiftService
