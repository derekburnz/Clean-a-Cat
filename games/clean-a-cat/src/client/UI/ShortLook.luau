--!strict
-- ShortLook: the face of a buy button the player cannot afford yet (switch shortRed, issue 3372, ShortLookRules).
--
--   ShortLook.face(top, bottom)   the window's own "can't afford" colours, or the clear red while the switch is on
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShortLookRules = require(Shared:WaitForChild("ShortLookRules"))

local ShortLook = {}

function ShortLook.face(top: Color3, bottom: Color3): (Color3, Color3)
	return ShortLookRules.face(LiveFlags.isOn, top, bottom)
end

return ShortLook
