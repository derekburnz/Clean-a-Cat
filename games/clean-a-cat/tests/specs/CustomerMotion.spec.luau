--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local CustomerMotion =
		require(Client:WaitForChild("Effects"):WaitForChild("CustomerMotion")) :: any

	local function near(a: Vector3?, b: Vector3): boolean
		return a ~= nil and (a - b).Magnitude < 1e-6
	end

	describe("CustomerMotion.hinge (jointParts, issue 1240)", function()
		local low = Vector3.new(-0.3, -1.6, -0.3)
		local high = Vector3.new(0.3, 0, 0.3)
		it("keeps an authored pivot that sits on the joint's parts", function()
			expect(CustomerMotion.hinge("LegL", low, high, Vector3.new(0, -0.1, 0))).to.equal(nil)
		end)
		it("puts a stale leg or arm pivot back at the top middle of its box", function()
			local stale = Vector3.new(40, 2, -12)
			expect(near(CustomerMotion.hinge("LegL", low, high, stale), Vector3.new(0, 0, 0))).to.equal(
				true
			)
			expect(near(CustomerMotion.hinge("ArmR", low, high, stale), Vector3.new(0, 0, 0))).to.equal(
				true
			)
		end)
		it("hinges a stale head at the bottom middle and anything else at the middle", function()
			local stale = Vector3.new(0, 30, 0)
			expect(near(CustomerMotion.hinge("Head", low, high, stale), Vector3.new(0, -1.6, 0))).to.equal(
				true
			)
			expect(near(CustomerMotion.hinge("Hammer", low, high, stale), Vector3.new(0, -0.8, 0))).to.equal(
				true
			)
		end)
		it("trusts a pivot just outside the box, within the slack", function()
			local just = Vector3.new(0, CustomerMotion.PIVOT_SLACK - 0.01, 0)
			expect(CustomerMotion.hinge("LegR", low, high, just)).to.equal(nil)
		end)
	end)

	describe("CustomerMotion.stepHome and turnHome (washHome, issue 1343)", function()
		local DT = 1 / 30
		it("brings a 2.11 stud step home in 14 to 15 frames, never past 0", function()
			local step, frames = 2.11, 0
			while step > 0 and frames < 100 do
				local nextStep = CustomerMotion.stepHome(step, DT)
				expect(nextStep >= 0).to.equal(true)
				expect(step - nextStep <= CustomerMotion.STEP_HOME * DT + 1e-9).to.equal(true)
				step = nextStep
				frames += 1
			end
			expect(frames >= 14 and frames <= 15).to.equal(true)
		end)
		it("brings a small step home in one frame, and a negative one too", function()
			expect(CustomerMotion.stepHome(0.1, DT)).to.equal(0)
			expect(CustomerMotion.stepHome(-0.1, DT)).to.equal(0)
		end)
		it("eases a lean home and snaps it to 0 at the end", function()
			local angle, frames = 0.5, 0
			while angle ~= 0 and frames < 200 do
				local eased = CustomerMotion.turnHome(angle, DT)
				expect(math.abs(eased) < math.abs(angle)).to.equal(true)
				angle = eased
				frames += 1
			end
			expect(angle).to.equal(0)
			expect(frames > 1).to.equal(true)
		end)
	end)

	describe("CustomerMotion.frameNow (jointParts, issue 1390)", function()
		it("is nil when no tracked part is left, so place falls back", function()
			expect(CustomerMotion.frameNow({}, {})).to.equal(nil)
		end)
	end)
end
