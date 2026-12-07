--!strict
-- OwnerSit: a waiting owner sits on their seat (switch ownerSit; issue 1890 and Gameplay's waitSeats, 1867). Gameplay's
-- Spa/OwnerPickup walks each owner to just in front of their seat (WaitAreaRules.SEAT_FRONT), facing away from it,
-- and marks the figure with WaitAreaRules.SEAT_ATTRIBUTE (the seat's place, a Vector3). Once the owner has stopped
-- there, CustomerFigure eases them down onto it: the body slides back over the seat and drops until the hips rest on
-- it, both legs swing forward and the hands come to the lap. The look round goes on. As soon as they walk again (to
-- pick up their clean cat, or off) they stand up while they set off. Seats inside the spa (spaInside, SpotWaitSeats)
-- and outside read the same way. Reduced Motion: they sit and stand at once, with no ease.
-- Client only and cosmetic: it changes only where this device draws the owner's parts.
--
--   OwnerSit.near(ground, seat) -> boolean               pure: whether a figure standing at `ground` is at that seat
--   OwnerSit.shift(ground, seat, legLength) -> Vector3   pure: how far the body moves to sit, in world studs
--   OwnerSit.start(isOn)                                  binds once: hands CustomerFigure the seat of each figure
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WaitAreaRules = require(Shared:WaitForChild("WaitAreaRules"))

local OwnerSit = {}

OwnerSit.FLAG = "ownerSit"
OwnerSit.ATTRIBUTE = WaitAreaRules.SEAT_ATTRIBUTE
OwnerSit.REACH = WaitAreaRules.SEAT_FRONT + 0.7 -- studs, level: how far from the seat a stopped owner still sits
OwnerSit.MOST_DROP = 0.75 -- of the leg's length: the deepest the hips go, whatever the seat says
OwnerSit.LEG = math.rad(85) -- both legs forward, thighs about level
OwnerSit.ARM = math.rad(22) -- the hands forward onto the lap
OwnerSit.EASE = 6 -- a second: how fast they sit down and stand up

local function level(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function OwnerSit.near(ground: Vector3, seat: Vector3): boolean
	return (level(seat) - level(ground)).Magnitude <= OwnerSit.REACH
end

-- Back over the seat on the level, and down until the hips (a leg's length over the ground) rest on the seat's top.
function OwnerSit.shift(ground: Vector3, seat: Vector3, legLength: number): Vector3
	local drop = math.clamp(ground.Y + legLength - seat.Y, 0, legLength * OwnerSit.MOST_DROP)
	return level(seat) - level(ground) - Vector3.new(0, drop, 0)
end

local bound = false

function OwnerSit.start(isOn: () -> boolean)
	if bound then
		return
	end
	bound = true
	local CustomerFigure = require(script.Parent:WaitForChild("CustomerFigure")) :: any
	CustomerFigure.seatOf = function(model: Model): Vector3?
		if not isOn() then
			return nil
		end
		local seat = model:GetAttribute(OwnerSit.ATTRIBUTE)
		return if typeof(seat) == "Vector3" then seat :: Vector3 else nil
	end
end

return OwnerSit
