--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildReadyRules = require(Shared:WaitForChild("BuildReadyRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local SaveSchema = require(Shared:WaitForChild("SaveSchema"))

	local function state(coins: number): BuildRules.State
		return { coins = coins, stations = {}, builds = {} }
	end

	describe("BuildReadyRules.hold", function()
		it("leaves a running build alone and moves one whose time is up out of its slot", function()
			local s = state(100)
			local ready: BuildReadyRules.Ready = {}
			BuildRules.start(s, "BrushTable", 1000)
			local ends = s.builds.station.endsAt
			expect(#BuildReadyRules.hold(s, ready, ends - 1)).to.equal(0)
			expect(s.builds.station).to.be.ok()
			local held = BuildReadyRules.hold(s, ready, ends)
			expect(held[1]).to.equal("BrushTable")
			expect(ready.BrushTable).to.equal(ends)
			expect(s.builds.station).to.equal(nil)
			-- waiting is not built: nothing finished by itself
			expect(s.stations.BrushTable).to.equal(nil)
		end)

		it("holds a build that ran out while the player was away", function()
			local s = state(100)
			local ready: BuildReadyRules.Ready = {}
			BuildRules.start(s, "BrushTable", 1000)
			expect(BuildReadyRules.hold(s, ready, 1000 + 7 * 86400)[1]).to.equal("BrushTable")
			expect(s.stations.BrushTable).to.equal(nil)
		end)

		it("frees the builder slot: another build starts while the first waits", function()
			local s = state(1000)
			local ready: BuildReadyRules.Ready = {}
			BuildRules.start(s, "BrushTable", 0)
			BuildReadyRules.hold(s, ready, 5000)
			expect(BuildRules.canStart(s, "PottedPlants")).to.equal(true)
			expect(BuildRules.start(s, "PottedPlants", 5000) > 0).to.equal(true)
			-- and when that one runs out too, both wait
			BuildReadyRules.hold(s, ready, 50000)
			local list = BuildReadyRules.list(ready)
			expect(#list).to.equal(2)
			expect(list[1]).to.equal("BrushTable") -- ready first, listed first
			expect(list[2]).to.equal("PottedPlants")
		end)
	end)

	describe("BuildReadyRules.collect", function()
		it("builds a waiting build on the tap, once", function()
			local s = state(100)
			local ready: BuildReadyRules.Ready = {}
			BuildRules.start(s, "BrushTable", 0)
			BuildReadyRules.hold(s, ready, 5000)
			expect(BuildReadyRules.collect(s, ready, "BrushTable")).to.equal("BrushTable")
			expect(s.stations.BrushTable).to.equal(true)
			expect(ready.BrushTable).to.equal(nil)
			expect(BuildReadyRules.collect(s, ready, "BrushTable")).to.equal(nil) -- a second tap
		end)

		it("takes a slot name for the build of that slot that was ready first", function()
			local s = state(0)
			local ready: BuildReadyRules.Ready =
				{ PottedPlants = 300, BrushTable = 200, Garden = 100 }
			expect(BuildReadyRules.collect(s, ready, "station")).to.equal("BrushTable")
			expect(BuildReadyRules.collect(s, ready, "room")).to.equal("Garden")
			expect(BuildReadyRules.collect(s, ready, "room")).to.equal(nil)
			expect(BuildReadyRules.collect(s, ready, "station")).to.equal("PottedPlants")
		end)

		it(
			"refuses a build that still runs, one that never started and anything that is not a name",
			function()
				local s = state(100)
				local ready: BuildReadyRules.Ready = {}
				BuildRules.start(s, "BrushTable", 0)
				BuildReadyRules.hold(s, ready, 1) -- not up yet
				expect(BuildReadyRules.collect(s, ready, "BrushTable")).to.equal(nil)
				expect(BuildReadyRules.collect(s, ready, "station")).to.equal(nil)
				expect(BuildReadyRules.collect(s, ready, "Dryer")).to.equal(nil)
				expect(BuildReadyRules.collect(s, ready, "Rocket")).to.equal(nil)
				expect(BuildReadyRules.collect(s, ready, 7)).to.equal(nil)
				expect(BuildReadyRules.collect(s, ready, nil)).to.equal(nil)
				expect(BuildReadyRules.collect(s, ready, { "BrushTable" })).to.equal(nil)
				expect(s.stations.BrushTable).to.equal(nil)
			end
		)
	end)

	describe("BuildReadyRules.drain", function()
		it("builds every waiting build when the switch goes off", function()
			local s = state(0)
			local ready: BuildReadyRules.Ready = { BrushTable = 200, Garden = 100 }
			local done = BuildReadyRules.drain(s, ready)
			expect(#done).to.equal(2)
			expect(s.stations.BrushTable).to.equal(true)
			expect(s.stations.Garden).to.equal(true)
			expect(next(ready)).to.equal(nil)
		end)

		it("builds only what `keep` does not hold back", function()
			local s = state(0)
			local ready: BuildReadyRules.Ready = { BrushTable = 200, Garden = 100 }
			local done = BuildReadyRules.drain(s, ready, function(id: string): boolean
				return id == "Garden"
			end)
			expect(#done).to.equal(1)
			expect(done[1]).to.equal("BrushTable")
			expect(ready.Garden).to.equal(100)
			expect(s.stations.Garden).to.equal(nil)
		end)
	end)

	describe("BuildReadyRules.blocks", function()
		it("says to tap a build that waits, or the one it needs first", function()
			local ready: BuildReadyRules.Ready = { SecondTub = 10 }
			expect(BuildReadyRules.blocks(ready, "SecondTub")).to.equal(
				"Second Tub is ready. Tap it to finish"
			)
			expect(BuildReadyRules.blocks(ready, "ThirdTub")).to.equal(
				"Tap the Second Tub to finish it first"
			)
			expect(BuildReadyRules.blocks(ready, "PottedPlants")).to.equal(nil)
			expect(BuildReadyRules.blocks({}, "ThirdTub")).to.equal(nil)
			expect(BuildReadyRules.blocks(ready, "Rocket")).to.equal(nil)
		end)
	end)

	describe("BuildReadyRules and the save", function()
		it("reads only known items with a real time out of a damaged save", function()
			local nan = 0 / 0
			local clean = BuildReadyRules.clean({
				BrushTable = 5,
				Rocket = 5,
				Dryer = "soon",
				Garden = nan,
				FishTank = math.huge,
				[3] = 5,
			})
			expect(clean.BrushTable).to.equal(5)
			local count = 0
			for _ in clean do
				count += 1
			end
			expect(count).to.equal(1)
			expect(next(BuildReadyRules.clean(nil))).to.equal(nil)
			expect(next(BuildReadyRules.clean("x"))).to.equal(nil)
		end)

		it("calls a newer server's waiting build a stranger, and nothing else", function()
			expect(BuildReadyRules.isStranger("Rocket", 5)).to.equal(true)
			expect(BuildReadyRules.isStranger("Rocket", "soon")).to.equal(false)
			expect(BuildReadyRules.isStranger("BrushTable", 5)).to.equal(false)
		end)

		it("is a field a new save lacks and an old save loads without", function()
			local fresh = SaveSchema.template(0) :: any
			expect(fresh.readyBuilds).to.equal(nil)
			local old = SaveSchema.migrate({ version = SaveSchema.VERSION, coins = 5 }, 0) :: any
			expect(old.readyBuilds).to.equal(nil)
			-- and a save that holds it keeps it through a load
			local held = SaveSchema.migrate(
				{ version = SaveSchema.VERSION, readyBuilds = { BrushTable = 5 } },
				0
			) :: any
			expect(held.readyBuilds.BrushTable).to.equal(5)
		end)

		it("names the switch, the remote and the start notice the tracker uses", function()
			expect(BuildReadyRules.FLAG).to.equal("buildTrack")
			expect(BuildReadyRules.REMOTE).to.equal("RequestCollectBuild")
			expect(BuildReadyRules.startText("Second Tub")).to.equal("Started building: Second Tub")
		end)
	end)
	describe("the Second Builder's slot (anyTwoBuilds, issue 4049)", function()
		it(
			"holds a build that ran in the extra slot and collects it by item or by that slot",
			function()
				local s: BuildRules.State = {
					coins = 0,
					stations = {},
					builds = { [BuildRules.EXTRA] = { item = "BrushTable", endsAt = 10 } },
				}
				local ready: BuildReadyRules.Ready = {}
				expect(BuildReadyRules.hold(s, ready, 10)[1]).to.equal("BrushTable")
				expect(s.builds[BuildRules.EXTRA]).to.equal(nil)
				expect(BuildReadyRules.pick(ready, BuildRules.EXTRA)).to.equal("BrushTable")
				expect(BuildReadyRules.pick(ready, "BrushTable")).to.equal("BrushTable")
				expect(BuildReadyRules.pick(ready, "room")).to.equal(nil)
			end
		)
	end)
end
