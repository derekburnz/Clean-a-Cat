--!strict
-- HelperOwnerController: the HelperOwner remote (SpaService.takeForWorker and WorkerService, issue 2893) to
-- Spa/OwnerPickup, behind the switch helperWait. The server sends it to the spa's owner only: "take" as one of their
-- helpers takes a customer's cat from the line (that customer goes to wait in the waiting area), "back" when that
-- helper's wash is done (the cat goes home with them once the helper has carried it back). Cosmetic and client only:
-- bad arguments are dropped and nothing is sent back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local WorkerRules = require(Shared:WaitForChild("WorkerRules"))

local HelperOwnerController = {}

local HELPER_FLAG = "helperWait"

-- Lazy, as EffectsController does: Spa/OwnerPickup requires the effects modules, which start much when first required.
local function pickup(): any
	return require(script.Parent.Parent:WaitForChild("Spa"):WaitForChild("OwnerPickup")) :: any
end

function HelperOwnerController.Start()
	Remotes.event("HelperOwner").OnClientEvent:Connect(
		function(what: unknown, id: unknown, a: unknown, kind: unknown)
			if not LiveFlags.isOn(HELPER_FLAG) then
				return
			end
			if type(id) ~= "string" or WorkerRules.WORKERS[id] == nil then
				return
			end
			if type(a) ~= "number" or a ~= a then
				return
			end
			local name: string? = if type(kind) == "string" then kind else nil
			if what == "take" then
				pickup().helperTake(id, a)
			elseif what == "back" then
				pickup().helperBack(id, a, name)
			end
		end
	)
end

return HelperOwnerController
