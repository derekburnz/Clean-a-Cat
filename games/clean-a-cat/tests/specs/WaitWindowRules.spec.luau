--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local WaitWindowRules = require(Shared:WaitForChild("WaitWindowRules"))
	local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local SpaLayout = require(Shared:WaitForChild("SpaLayout"))

	local function keys(list: { CatalogueRules.Placement }): { [string]: boolean }
		local out: { [string]: boolean } = {}
		for _, entry in list do
			out[entry.key] = true
		end
		return out
	end

	local function seatKeys(list: { CatalogueRules.Placement }): number
		local count = 0
		for _, entry in list do
			if WaitWindowRules.tierOf(entry.key) then
				count += 1
			end
		end
		return count
	end

	describe("WaitWindowRules", function()
		it("is behind its own switch, off by default, and only in the walk-in spa", function()
			expect(LiveFlags.OFF_BY_DEFAULT[WaitWindowRules.FLAG]).to.equal(true)
			local all = function(_: string): boolean
				return true
			end
			expect(WaitWindowRules.on(true, all)).to.equal(true)
			expect(WaitWindowRules.on(false, all)).to.equal(false)
			expect(WaitWindowRules.on(true, function(_: string): boolean
				return false
			end)).to.equal(false)
		end)

		it("needs a seat for the player and each helper", function()
			-- Derek: 1 helper 2 chairs, 2 helpers 3, 3 helpers 4; with none the smallest build (2 seats)
			expect(WaitWindowRules.leastTier(0)).to.equal(1)
			expect(WaitWindowRules.leastTier(1)).to.equal(1)
			expect(WaitWindowRules.leastTier(2)).to.equal(2)
			expect(WaitWindowRules.leastTier(3)).to.equal(3)
			expect(WaitWindowRules.leastTier(9)).to.equal(3)
			expect(WaitWindowRules.leastTier(0 / 0)).to.equal(1)
		end)

		it("reads the tier from a placement key only", function()
			expect(WaitWindowRules.tierOf("WaitSeats2_SpotWaitSeats")).to.equal(2)
			expect(WaitWindowRules.tierOf("Counter2_SpotCounterTier")).to.equal(nil)
			expect(WaitWindowRules.tierOf("WaitSeats")).to.equal(nil)
		end)

		it("adds, swaps up or keeps the seats", function()
			local garden: CatalogueRules.Placement =
				{ key = "FrontGarden_SpotFrontGarden", model = "x", spot = "SpotFrontGarden" }
			-- nothing built: the least for two helpers is added, the rest kept
			local added = WaitWindowRules.withSeats({ garden }, 2)
			expect(keys(added)["WaitSeats2_SpotWaitSeats"]).to.equal(true)
			expect(keys(added)["FrontGarden_SpotFrontGarden"]).to.equal(true)
			expect(seatKeys(added)).to.equal(1)
			for _, entry in added do
				if entry.key == "WaitSeats2_SpotWaitSeats" then
					expect(entry.model).to.equal(CatalogueRules.PLACES.WaitSeats2.model)
					expect(entry.spot).to.equal(WaitWindowRules.SEATS_SPOT)
				end
			end
			-- a smaller build is swapped for the least
			local built1: CatalogueRules.Placement =
				{ key = "WaitSeats1_SpotWaitSeats", model = "m1", spot = "SpotWaitSeats" }
			local swapped = WaitWindowRules.withSeats({ built1, garden }, 3)
			expect(keys(swapped)["WaitSeats3_SpotWaitSeats"]).to.equal(true)
			expect(keys(swapped)["WaitSeats1_SpotWaitSeats"]).to.equal(nil)
			expect(seatKeys(swapped)).to.equal(1)
			-- a bigger build stays as built
			local built3: CatalogueRules.Placement =
				{ key = "WaitSeats3_SpotWaitSeats", model = "m3", spot = "SpotWaitSeats" }
			local kept = WaitWindowRules.withSeats({ built3 }, 1)
			expect(#kept).to.equal(1)
			expect(kept[1]).to.equal(built3)
		end)

		it("sells a seat card's tips, not its seats, with free seats standing", function()
			local on = function(_: string): boolean
				return true
			end
			local off = function(flag: string): boolean
				return flag ~= WaitWindowRules.FLAG
			end
			expect(WaitWindowRules.say("WaitSeats2", "3 seats, +15% tips", on)).to.equal(
				"Comfier seats, +15% tips"
			)
			expect(WaitWindowRules.say("WaitSeats1", "2 seats for waiting owners", on)).to.equal(
				WaitWindowRules.SEATS_SAY
			)
			expect(WaitWindowRules.say("WaitSeats2", "3 seats, +15% tips", off)).to.equal(
				"3 seats, +15% tips"
			)
			expect(WaitWindowRules.INSIDE_FLAG).to.equal(SpaLayout.INSIDE_FLAG)
			expect(WaitWindowRules.say("RugSet", "Heart bars last 10% longer", on)).to.equal(
				"Heart bars last 10% longer"
			)
		end)

		it("has a picture for every tier it may stand", function()
			for tier = 1, WaitWindowRules.TIERS do
				expect(CatalogueRules.PLACES[`{WaitWindowRules.SEATS_PREFIX}{tier}`] ~= nil).to.equal(
					true
				)
			end
		end)

		it("moves only spots the walk-in room has", function()
			for name in WaitWindowRules.SPOTS do
				expect(SpaLayout.INSIDE_SPOTS[name] ~= nil).to.equal(true)
			end
		end)

		it("keeps the Covered Bench clear of the walls and the doorway", function()
			-- the Covered Bench's reach from its pivot, from Model-Agent's model: 6.61 one side, 7.3 to the table,
			-- 1.64 in front and 2.04 behind; turned half round, its back faces the front wall
			local seats = WaitWindowRules.SPOTS.SpotWaitSeats
			-- a point of the model in the plot: turned by the spot's yaw about Y (as CFrame.Angles), then moved
			local function world(x: number, z: number): (number, number)
				local c, s = math.cos(seats.yaw), math.sin(seats.yaw)
				return seats.position.X + c * x + s * z, seats.position.Z - s * x + c * z
			end
			local lx, lz = world(6.61, 2.04)
			local rx, rz = world(-7.3, -1.64)
			local left = { X = lx, Z = lz }
			local right = { X = rx, Z = rz }
			expect(math.min(left.X, right.X) > -23.8).to.equal(true) -- the side wall
			expect(math.max(left.X, right.X) < -9).to.equal(true) -- the doorway
			expect(math.min(left.Z, right.Z) > -15.75).to.equal(true) -- the curtains on the front wall
		end)
	end)
end
