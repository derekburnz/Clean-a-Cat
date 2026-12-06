--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local FoamBuild = require(Client:WaitForChild("Effects"):WaitForChild("FoamBuild")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("FoamBuild (foamBuild, issue 1726)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, FoamBuild.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[FoamBuild.FLAG]).to.equal(true)
		end)
		it("feeds the nearest clump within reach, and none out of reach", function()
			local points = { Vector3.new(0, 0, 0), Vector3.new(0.2, 0, 0), Vector3.new(3, 0, 0) }
			expect(FoamBuild.mergeIndex(points, Vector3.new(0.15, 0, 0))).to.equal(2)
			expect(FoamBuild.mergeIndex(points, Vector3.new(1.5, 0, 0))).to.equal(nil)
			expect(FoamBuild.mergeIndex({}, Vector3.new(0, 0, 0))).to.equal(nil)
			expect(FoamBuild.nearestIndex(points, Vector3.new(1.8, 0, 0))).to.equal(3)
		end)
		it("grows a clump a step at a time up to its biggest", function()
			expect(FoamBuild.grown(0.4)).to.be.near(0.4 + FoamBuild.GROW, 1e-9)
			local size = 0.3
			for _ = 1, 50 do
				size = FoamBuild.grown(size)
			end
			expect(size).to.equal(FoamBuild.BIG)
		end)
		it("sits a blob's middle under the fur, so less than half of it shows", function()
			expect(FoamBuild.offset(0.5) < 0).to.equal(true)
			expect(FoamBuild.offset(0.5) > -0.25).to.equal(true)
		end)
		it(
			"sweeps a blob no cat holds or one welded to a cat that left (issue 1788 fix)",
			function()
				expect(FoamBuild.stray(true, true)).to.equal(false)
				expect(FoamBuild.stray(false, true)).to.equal(true)
				expect(FoamBuild.stray(true, false)).to.equal(true)
			end
		)
	end)
end
