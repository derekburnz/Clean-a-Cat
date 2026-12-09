--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuilderPuff = require(Client:WaitForChild("Effects"):WaitForChild("BuilderPuff")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("BuilderPuff.change", function()
		it("says nothing on the first look", function()
			expect(BuilderPuff.change(nil, true)).to.equal(nil)
			expect(BuilderPuff.change(nil, false)).to.equal(nil)
		end)

		it("says arrive and leave on a change, nothing when unchanged", function()
			expect(BuilderPuff.change(false, true)).to.equal("arrive")
			expect(BuilderPuff.change(true, false)).to.equal("leave")
			expect(BuilderPuff.change(true, true)).to.equal(nil)
		end)

		it("uses the builderAway switch, which is off by default", function()
			expect(BuilderPuff.FLAG).to.equal("builderAway")
			expect((LiveFlags.OFF_BY_DEFAULT :: any).builderAway).to.equal(true)
		end)
	end)

	describe("BuilderPuff.walkHome", function()
		it("walks from where he is toward home at his own height and gets there", function()
			local from = Vector3.new(10, 3, 0)
			local home = Vector3.new(0, 0.5, 0)
			local at, there = BuilderPuff.walkHome(from, home, 0)
			expect(there).to.equal(false)
			expect(at.Y).to.be.near(3, 1e-6)
			local mid = BuilderPuff.walkHome(from, home, 1)
			expect(mid.X).to.be.near(10 - BuilderPuff.SPEED, 1e-4)
			local last, done = BuilderPuff.walkHome(from, home, 10)
			expect(done).to.equal(true)
			expect(last.X).to.be.near(0, 1e-4)
			expect(last.Y).to.be.near(3, 1e-6)
		end)

		it("never takes longer than MAX_WALK, however far", function()
			local _, done = BuilderPuff.walkHome(
				Vector3.new(500, 0, 0),
				Vector3.new(0, 0, 0),
				BuilderPuff.MAX_WALK
			)
			expect(done).to.equal(true)
		end)

		it("is home at once when already there", function()
			local _, done = BuilderPuff.walkHome(Vector3.new(1, 0, 1), Vector3.new(1, 0, 1), 0)
			expect(done).to.equal(true)
		end)
	end)
end
