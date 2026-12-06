--!strict
-- CounterHop: a counter cat hops to its new spot when the line steps down (switch counterHop, issue 1725, the counter
-- cat's half). Derek, 2026-12-04: "make the moving down line smoother for when customers leave/cat is done".
--
-- With counterSeat on, CustomerWalkController puts a cat that sits on the counter back on it every frame of its
-- customer's walk, on the straight line from where it sat to its new spot, `share` of the way. That share is the
-- walk's own: a short shuffle walks it at a steady pace, so the cat set off and stopped at full speed and slid along
-- the counter. With this switch on the cat eases out and in over the move and makes one small hop on the way, the
-- way a real cat would jump along a counter. The walk and the customer stay Gameplay's (issue 1579).
--
--   comfort  Reduced Motion: the eased slide with no hop
--
-- Client only and cosmetic: it decides where a cat is drawn between two spots the server already chose.
--
--   CounterHop.along(share, distance, hop) -> (s, lift)  pure: the eased share of the way and the lift in studs;
--                                                       with `hop` false the eased slide only
--   CounterHop.frame(from, to, share, hop) -> CFrame   where the cat is `share` (0 to 1) of the way
--   CounterHop.height(distance) -> number              pure: the hop's top in studs for a move of `distance`
--   CounterHop.place(from, to, share) -> CFrame         the frame for now: the plain line with the switch off
--   CounterHop.move(cat, from, to, share)               (issue 1840) puts the cat there with its idle pose kept on
--                                                       (CatMotion.carry): `from` is where it sat, pose and all
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CounterHop = {}

CounterHop.FLAG = "counterHop"
CounterHop.HOP = 0.7 -- studs: the hop's top for a full step down
CounterHop.SHARE = 0.25 -- a short move hops no higher than this share of its length

local function smooth(u: number): number
	local t = math.clamp(u, 0, 1)
	return t * t * (3 - 2 * t)
end

function CounterHop.height(distance: number): number
	return math.min(CounterHop.HOP, math.max(distance, 0) * CounterHop.SHARE)
end

function CounterHop.along(share: number, distance: number, hop: boolean): (number, number)
	local s = smooth(share)
	if not hop then
		return s, 0
	end
	return s, CounterHop.height(distance) * math.sin(math.pi * s)
end

function CounterHop.frame(from: CFrame, to: CFrame, share: number, hop: boolean): CFrame
	local s, lift = CounterHop.along(share, (to.Position - from.Position).Magnitude, hop)
	return from:Lerp(to, s) + Vector3.new(0, lift, 0)
end

local LiveFlags: any = nil
local Comfort: any = nil

function CounterHop.place(from: CFrame, to: CFrame, share: number): CFrame
	if LiveFlags == nil then
		LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
	end
	if not LiveFlags.isOn(CounterHop.FLAG) then
		return from:Lerp(to, math.clamp(share, 0, 1))
	end
	if Comfort == nil then
		Comfort = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort")) :: any
	end
	local CatMotion: any = nil

	-- (issue 1840) The slide works in the cat's rest frame and CatMotion puts its idle pose back on every frame, so the
	-- pose (a loaf sits 0.23 studs lower) no longer flickers in on CatMotion's steps only.
	function CounterHop.move(cat: Model, from: CFrame, to: CFrame, share: number)
		if CatMotion == nil then
			CatMotion = require(script.Parent:WaitForChild("CatMotion")) :: any
		end
		CatMotion.carry(cat, CounterHop.place(CatMotion.rest(cat, from), to, share))
	end

	return CounterHop.frame(from, to, share, not Comfort.reducedMotion())
end

local CatMotion: any = nil

-- (issue 1840) The slide works in the cat's rest frame and CatMotion puts its idle pose back on every frame, so the
-- pose (a loaf sits 0.23 studs lower) no longer flickers in on CatMotion's steps only.
function CounterHop.move(cat: Model, from: CFrame, to: CFrame, share: number)
	if CatMotion == nil then
		CatMotion = require(script.Parent:WaitForChild("CatMotion")) :: any
	end
	CatMotion.carry(cat, CounterHop.place(CatMotion.rest(cat, from), to, share))
end

return CounterHop
