--!strict
-- PerfumeJet: the mist that shoots out of the perfume bottle at a tapped circle (switch perfumeJet, issue 5213;
-- PerfumeJetRules). One burst of the preset perfumeJet, strung out from the nozzle to the circle, where it
-- stops and fades; the soft puff on the cat at a hit is StepCues'. Client only and cosmetic; ScrubController.sprayWait calls it.
--
--   PerfumeJet.fire(from, to)   from the nozzle to the circle, both in the world
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PerfumeJetRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PerfumeJetRules"))

local PerfumeJet = {}

PerfumeJet.PRESET = "perfumeJet"

function PerfumeJet.fire(from: Vector3, to: Vector3)
	local way = to - from
	if way.Magnitude < 1e-2 then
		return
	end
	local Effects = require(script.Parent) :: any
	-- the emitters blow along +Y: a look at the circle, tipped so its up is the way there
	local frame = CFrame.lookAt(from, to) * CFrame.Angles(-math.pi / 2, 0, 0)
	Effects.burstFrom(
		PerfumeJet.PRESET,
		frame,
		PerfumeJetRules.speed(way.Magnitude),
		PerfumeJetRules.SLOWEST
	)
end

return PerfumeJet
