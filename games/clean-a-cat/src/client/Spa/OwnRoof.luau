--!strict
-- OwnRoof (switch doorMarks, issue 3518): whether the local player's own spa roof or ceiling stands over their head,
-- the same test OutdoorWalkController and Audio/MusicZone use for "inside a spa", but only against the player's own
-- plot. With doorMarks on, the world "!" marks (TownGiftController, WalkUpController) count the player as outside
-- their spa as soon as they step out of its doors, not only once they are SPA_RADIUS studs from the plot's middle.
-- Derek, 2026-12-17: "make the exclamation marks show up sooner when leaving spa like right after going out doors not
-- leaving entire property". Client only; reads nothing from the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OutdoorWalkRules = require(Shared:WaitForChild("OutdoorWalkRules"))
local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

local OwnRoof = {}

-- Whether the own spa's roof or ceiling is over `feet` (the HumanoidRootPart's position). False with no plot yet.
function OwnRoof.over(feet: Vector3): boolean
	local slot = SpaLayout.slotOf(Players.LocalPlayer)
	local plot = if slot then SpaLayout.plotModel(slot) else nil
	if plot == nil then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { plot }
	-- from just over the head, so the floor of an upper room or a step never counts as a roof
	local head = feet + Vector3.yAxis * 3
	return Workspace:Raycast(head, Vector3.yAxis * OutdoorWalkRules.ROOF_REACH, params) ~= nil
end

return table.freeze(OwnRoof)
