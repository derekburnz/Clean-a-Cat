--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HotelLifeRules = require(Shared:WaitForChild("HotelLifeRules"))
local HotelStrollRules = require(Shared:WaitForChild("HotelStrollRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

-- the playroom's kinds, as CleanACat_Area_HotelPlay lists them
local KINDS = {
	"tree",
	"tree",
	"tree",
	"tree",
	"tree",
	"tree",
	"tree",
	"tree",
	"bed",
	"bed",
	"bed",
	"bed",
	"tunnel",
	"tunnel",
	"bowl",
	"bowl",
	"bowl",
	"shelf",
	"shelf",
	"perch",
	"perch",
	"condo",
	"toy",
	"toy",
	"toy",
}

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-4
end

return function()
	describe("HotelLifeRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, HotelLifeRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HotelLifeRules.FLAG]).to.equal(true)
		end)

		it("gives each kind of spot its activity", function()
			expect(HotelLifeRules.activity("tree")).to.equal("perch")
			expect(HotelLifeRules.activity("bowl")).to.equal("eat")
			expect(HotelLifeRules.activity("tunnel")).to.equal("tunnel")
			expect(HotelLifeRules.activity("bed")).to.equal("doze")
			expect(HotelLifeRules.activity("toy")).to.equal("play")
			expect(HotelLifeRules.activity(nil)).to.equal(HotelLifeRules.DEFAULT)
			expect(HotelLifeRules.sits("bowl")).to.equal(false)
			expect(HotelLifeRules.sits("tree")).to.equal(true)
		end)

		it("puts three guests on three different activities, whatever the picks", function()
			for _, pick in { 0, 0.2, 0.5, 0.8, 0.999 } do
				local claims = {}
				local seen: { [string]: boolean } = {}
				for _, key in { "1", "2", "3" } do
					local spot = HotelLifeRules.claim(claims, KINDS, key, pick)
					expect(spot).to.be.ok()
					local activity = HotelLifeRules.activity(KINDS[spot :: number])
					expect(seen[activity]).to.equal(nil)
					seen[activity] = true
				end
			end
		end)

		it("moves a guest to another activity, never a spot someone holds", function()
			local claims = {}
			HotelLifeRules.claim(claims, KINDS, "1", 0.1)
			HotelLifeRules.claim(claims, KINDS, "2", 0.6)
			for _ = 1, 20 do
				local before: number? = nil
				for spot, holder in claims do
					if holder == "1" then
						before = spot
					end
				end
				local was = HotelLifeRules.activity(KINDS[before :: number])
				local spot = HotelLifeRules.claim(claims, KINDS, "1", math.random())
				expect(spot).to.be.ok()
				expect(claims[spot :: number]).to.equal("1")
				expect(HotelLifeRules.activity(KINDS[spot :: number]) ~= was).to.equal(true)
				local count = 0
				for _, holder in claims do
					if holder == "1" then
						count += 1
					end
				end
				expect(count).to.equal(1)
			end
		end)

		it("never sends two guests into the tunnel", function()
			local claims = { [13] = "runner" }
			for i = 1, 22 do
				local spot = HotelLifeRules.claim(claims, KINDS, tostring(i), 0.55)
				if spot then
					expect(spot ~= 14).to.equal(true)
				end
			end
		end)

		it("runs the tunnel and comes home facing the spot's way", function()
			local steps, total = HotelLifeRules.tunnelPlan(HotelLifeRules.tunnelStops(false), 2.6)
			expect(total > 0).to.equal(true)
			local start, face0 = HotelLifeRules.tunnelAt(steps, total, 0)
			expect(near(start, 0)).to.equal(true)
			expect(near(face0, 0)).to.equal(true)
			-- partway down the first leg it walks forward on its legs
			local mid, face, amount =
				HotelLifeRules.tunnelAt(steps, total, steps[1].start + steps[1].walk / 2)
			expect(mid > 0.5 and mid < HotelLifeRules.FORWARD_IN).to.equal(true)
			expect(near(face, 0)).to.equal(true)
			expect(amount > 0.5).to.equal(true)
			-- on the way back it faces back
			local _, back =
				HotelLifeRules.tunnelAt(steps, total, steps[2].start + steps[2].walk / 2)
			expect(near(back, math.pi)).to.equal(true)
			-- the end of the loop is home
			local home, faceHome = HotelLifeRules.tunnelAt(steps, total, total - 1e-3)
			expect(near(home, 0)).to.equal(true)
			expect(math.abs(faceHome) < 0.01).to.equal(true)
		end)

		it("goes right through from the entrance", function()
			local steps = HotelLifeRules.tunnelStops(true)
			expect(steps[2]).to.equal(HotelLifeRules.FORWARD_OUT)
		end)

		it("eats head down, sits on the tree and keeps its feet still on the spot", function()
			local eat = HotelLifeRules.pose("eat", 1, 0)
			expect(eat.headPitch < -0.4).to.equal(true)
			local perch = HotelLifeRules.pose("perch", 1, 0)
			expect(perch.pitch > 0.3).to.equal(true) -- the sit's nose up
			for _, activity in { "perch", "doze", "eat", "play" } do
				for t = 0, 10, 0.5 do
					local o = HotelLifeRules.pose(activity, t, 0.3)
					expect(math.abs(o.lift) < 0.3).to.equal(true)
				end
			end
		end)

		it("blends poses", function()
			local a = HotelStrollRules.stand()
			local b = HotelLifeRules.pose("eat", 0, 0)
			local half = HotelLifeRules.blend(a, b, 0.5)
			expect(near(half.headPitch, b.headPitch / 2)).to.equal(true)
			expect(near(HotelLifeRules.blend(a, b, 1).headPitch, b.headPitch)).to.equal(true)
		end)

		it("stays long enough on a spot to see the tunnel run", function()
			local _, total = HotelLifeRules.tunnelPlan(
				HotelLifeRules.tunnelStops(true),
				HotelLifeRules.WALK_SPEED
			)
			expect(HotelLifeRules.dwell("tunnel", 0) + 0.01 > total * 0.6).to.equal(true)
		end)
	end)

	describe("HotelStrollRules rises and settles", function()
		it("can walk off standing and sit down only at the end", function()
			local plan = HotelStrollRules.plan(5, 0, true, false, 20, false, true)
			expect(plan.rises).to.equal(false)
			local first = HotelStrollRules.at(plan, 0)
			expect(math.abs(first.pose.pitch) < 1e-3).to.equal(true)
			local last = HotelStrollRules.at(plan, plan.total - 1e-3)
			expect(last.pose.pitch > 0.3).to.equal(true)
			local stand = HotelStrollRules.plan(5, 0, true, false, 20, true, false)
			expect(math.abs(HotelStrollRules.at(stand, stand.total - 1e-3).pose.pitch) < 1e-3).to.equal(
				true
			)
		end)
	end)
end
