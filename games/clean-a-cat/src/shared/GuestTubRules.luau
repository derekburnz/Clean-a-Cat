--!strict
-- GuestTubRules: the wash tubs of the other players' spas on this device (switch guestTubs, issue 4913). A player's
-- wash tub is built by their own client only (ScrubController), so a visitor saw an empty mat. GuestTubController
-- clones the same model here for every spa near the camera; its look is the owner's TubLookRules.ATTRIBUTE.
local TubLookRules = require(script.Parent:WaitForChild("TubLookRules"))

local GuestTubRules = {}

GuestTubRules.FLAG = "guestTubs"
GuestTubRules.FOLDER = "GuestTubs" -- in Workspace
-- Never the own tub's name: the effects that find that one by name (TubLife, LaunchFx, BuildScene) leave these alone.
GuestTubRules.NAME = "GuestTub"
GuestTubRules.CHECK_SECONDS = 0.5
-- Studs from the camera. The spas of the town ring stand 150 from its middle and 150 apart, so one is near at a time
-- (a tub is about 90 parts). Between the two a tub stays as it is, so none comes and goes on the line.
GuestTubRules.NEAR = 90
GuestTubRules.FAR = 110

-- The model of a spa's tub, or nil while its owner's look has not arrived (the save is still loading). `look` is the
-- owner's attribute, `lookOn` the switch tubLook, `has` tells whether a model is there.
function GuestTubRules.asset(
	look: unknown,
	lookOn: boolean,
	has: (name: string) -> boolean
): string?
	if not lookOn then
		return TubLookRules.BASE_ASSET
	end
	if look == nil then
		return nil
	end
	return TubLookRules.asset(look, has)
end

-- Whether a tub `distance` studs from the camera stands, `standing` when it does now.
function GuestTubRules.stands(distance: number, standing: boolean): boolean
	return distance <= (if standing then GuestTubRules.FAR else GuestTubRules.NEAR)
end

return table.freeze(GuestTubRules)
