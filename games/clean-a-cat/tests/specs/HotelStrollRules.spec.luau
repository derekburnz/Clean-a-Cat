--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelStrollRules = require(Shared:WaitForChild("HotelStrollRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-4
end

local function legs(pose: HotelStrollRules.Pose): number
	return math.abs(pose.legF1) + math.abs(pose.legF2) + math.abs(pose.legB1) + math.abs(pose.legB2)
end

return function()
	describe("HotelStrollRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, HotelStrollRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelStrollRules.FLAG]).to.equal(true)
		end)

		it("gets up, stretches, turns, walks, turns and sits down in order", function()
			local plan = HotelStrollRules.plan(6, 0, true, true, 20)
			expect(plan.hop).to.equal(false)
			expect(near(plan.stretch0, HotelStrollRules.RISE)).to.equal(true)
			expect(near(plan.turn0 - plan.stretch0, HotelStrollRules.STRETCH)).to.equal(true)
			expect(near(plan.face0 - plan.walk0, 6 / HotelStrollRules.WALK_SPEED)).to.equal(true)
			expect(near(plan.total - plan.settle0, HotelStrollRules.SETTLE)).to.equal(true)
			-- it starts and ends sitting: nose up, back legs folded, where it was and where it goes
			local first = HotelStrollRules.at(plan, 0)
			expect(first.pose.pitch > 0.3).to.equal(true)
			expect(first.pose.legB1 > 0.9).to.equal(true)
			expect(first.along).to.equal(0)
			local last = HotelStrollRules.at(plan, plan.total - 1e-3)
			expect(last.pose.pitch > 0.3).to.equal(true)
			expect(last.along).to.equal(1)
			expect(near(last.heading, 2)).to.equal(true)
			-- standing square once up, before the stretch
			local up = HotelStrollRules.at(plan, plan.stretch0)
			expect(math.abs(up.pose.pitch) < 1e-3).to.equal(true)
		end)

		it("bows with the front legs out and the chest down mid stretch", function()
			local plan = HotelStrollRules.plan(4, 0, true, true, 20)
			local mid = HotelStrollRules.at(plan, plan.stretch0 + 0.38 * HotelStrollRules.STRETCH)
			expect(mid.pose.pitch < -0.3).to.equal(true)
			expect(mid.pose.legF1 > 1).to.equal(true)
			expect(mid.pose.pivot > 0.9).to.equal(true) -- about the back hips
			expect(mid.along).to.equal(0)
		end)

		it("walks on its legs along the way, facing where it goes", function()
			local plan = HotelStrollRules.plan(6, 0, true, false, 20)
			local walk = HotelStrollRules.at(plan, (plan.walk0 + plan.face0) / 2 + 0.11)
			expect(walk.heading).to.equal(1)
			expect(walk.along > 0.2 and walk.along < 0.8).to.equal(true)
			expect(legs(walk.pose) > 0.3).to.equal(true)
			-- the legs settle before it turns at the end
			local stop = HotelStrollRules.at(plan, plan.face0 - 1e-3)
			expect(legs(stop.pose) < 0.05).to.equal(true)
		end)

		it("hops up onto a tree at the end and off a shelf at the start", function()
			local climb = HotelStrollRules.plan(5, 2, true, false, 20)
			expect(climb.hop).to.equal(true)
			expect(near(climb.walkBefore, 5 - HotelStrollRules.LEAP_REACH)).to.equal(true)
			expect(climb.walkAfter).to.equal(0)
			local walking = HotelStrollRules.at(climb, (climb.walk0 + climb.crouch0) / 2)
			expect(walking.up).to.equal(0)
			local air = HotelStrollRules.at(climb, climb.air0 + climb.air / 2)
			expect(air.arc > HotelStrollRules.ARC).to.equal(true)
			expect(air.pose.pitch > 0).to.equal(true) -- nose up on a climb
			local landed = HotelStrollRules.at(climb, climb.after0)
			expect(landed.up).to.equal(1)
			local drop = HotelStrollRules.plan(5, -2, true, false, 20)
			expect(drop.walkBefore).to.equal(0)
			expect(near(drop.walkAfter, 5 - HotelStrollRules.LEAP_REACH)).to.equal(true)
			-- a small step up is a walk, not a hop
			expect(HotelStrollRules.plan(5, 0.3, true, false, 20).hop).to.equal(false)
		end)

		it("fits the time before the next move: drops the stretch, then walks faster", function()
			local tight = HotelStrollRules.plan(10, 0, true, true, 4.5)
			expect(tight.turn0 - tight.stretch0).to.equal(0)
			expect(tight.speed > HotelStrollRules.WALK_SPEED).to.equal(true)
			expect(tight.speed <= HotelStrollRules.WALK_SPEED * HotelStrollRules.FAST_WALK).to.equal(
				true
			)
			expect(tight.total <= 4.5 + 1e-3).to.equal(true)
		end)

		it("a pet guest stands at both ends", function()
			local plan = HotelStrollRules.plan(4, 0, false, false, 20)
			expect(plan.total - plan.settle0).to.equal(0)
			local first = HotelStrollRules.at(plan, 0)
			expect(math.abs(first.pose.pitch) < 1e-3).to.equal(true)
			local last = HotelStrollRules.at(plan, plan.total + 1)
			expect(math.abs(last.pose.pitch) < 1e-3).to.equal(true)
		end)

		it("stretches off a bed always, elsewhere about half the time", function()
			expect(HotelStrollRules.stretches("bed", 0.99)).to.equal(true)
			expect(HotelStrollRules.stretches("toy", 0.2)).to.equal(true)
			expect(HotelStrollRules.stretches("toy", 0.8)).to.equal(false)
			expect(HotelStrollRules.stretches(nil, 0.8)).to.equal(false)
		end)
	end)
end
