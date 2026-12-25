--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local HelperReturnRules = require(game:GetService("ReplicatedStorage").Shared.HelperReturnRules)
	local HelperFetchRules = require(game:GetService("ReplicatedStorage").Shared.HelperFetchRules)
	local TrailRules = require(game:GetService("ReplicatedStorage").Shared.TrailRules)
	local CounterRules = require(game:GetService("ReplicatedStorage").Shared.CounterRules)
	local WalkRules = require(game:GetService("ReplicatedStorage").Shared.WalkRules)

	-- How close the flat segment a to b comes to the counter's box (x from BAR_END_X, z BAR_FRONT_Z to BAR_BACK_Z).
	local function nearestToBar(a: Vector3, b: Vector3): number
		local best = math.huge
		for i = 0, 200 do
			local p = a:Lerp(b, i / 200)
			local dx = math.max(TrailRules.BAR_END_X - p.X, 0)
			local dz = math.max(TrailRules.BAR_FRONT_Z - p.Z, p.Z - TrailRules.BAR_BACK_Z, 0)
			best = math.min(best, math.sqrt(dx * dx + dz * dz))
		end
		return best
	end

	describe("HelperReturnRules (helperHandOver, issue 3344)", function()
		it("ships behind a switch that starts off, as does backClear", function()
			expect(table.find(LiveFlags.KEYS, HelperReturnRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[HelperReturnRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, CounterRules.BACK_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.BACK_FLAG]).to.equal(true)
		end)

		it("takes only whole waiting places 0 to MAX_SPOT from a report", function()
			expect(HelperReturnRules.spotOf(0)).to.equal(0)
			expect(HelperReturnRules.spotOf(3)).to.equal(3)
			expect(HelperReturnRules.spotOf(HelperReturnRules.MAX_SPOT)).to.equal(
				HelperReturnRules.MAX_SPOT
			)
			expect(HelperReturnRules.spotOf(HelperReturnRules.MAX_SPOT + 1)).to.equal(nil)
			expect(HelperReturnRules.spotOf(-1)).to.equal(nil)
			expect(HelperReturnRules.spotOf(1.5)).to.equal(nil)
			expect(HelperReturnRules.spotOf(0 / 0)).to.equal(nil)
			expect(HelperReturnRules.spotOf("2")).to.equal(nil)
			expect(HelperReturnRules.spotOf(nil)).to.equal(nil)
		end)

		it("finds the owner at their waiting spot, or in front of their seat", function()
			local spotAt = Vector3.new(-12, 0.5, -9.5)
			expect(HelperReturnRules.ownerAt(2, spotAt, {}, nil)).to.equal(spotAt)
			local seats = { Vector3.new(10, 2, -15), Vector3.new(12, 2, -15) }
			local front = Vector3.new(0, 0, 1)
			local first = HelperReturnRules.ownerAt(1, spotAt, seats, front)
			expect(math.abs(first.X - 10) < 1e-6).to.equal(true)
			expect(math.abs(first.Y - 0.5) < 1e-6).to.equal(true)
			expect(math.abs(first.Z - (-15 + 1.5)) < 1e-6).to.equal(true)
			-- past the last seat the row goes on, as OwnerPickup stands them
			local third = HelperReturnRules.ownerAt(3, spotAt, seats, front)
			expect(math.abs(third.X - 14) < 1e-6).to.equal(true)
			-- (seatApart) the fourth stands in the second row, in front of the first seat; without it the row's end
			local fourth = HelperReturnRules.ownerAt(4, spotAt, seats, front, true)
			expect(math.abs(fourth.X - 10) < 1e-6).to.equal(true)
			expect(fourth.Z > first.Z + 4).to.equal(true)
			expect(HelperReturnRules.ownerAt(4, spotAt, seats, front)).to.equal(third)
		end)

		it("walks round the counter's open end into the lobby, clear of the counter", function()
			local aisle: HelperFetchRules.Aisle =
				{ front = 20, lane = 4, counter = 3.7, cats = 1.1 }
			local from = Vector3.new(14, 0.5, 26)
			for _, owner in
				{
					Vector3.new(-12, 0.5, -9.5),
					Vector3.new(-18, 0.5, -9.5),
					Vector3.new(12, 0.5, -12.8),
				}
			do
				local via, stop = HelperReturnRules.route(from, owner, aisle)
				expect(#via >= 4).to.equal(true)
				local points = { from }
				for _, p in via do
					table.insert(points, p)
					expect(math.abs(p.Y - 0.5) < 1e-6).to.equal(true)
				end
				table.insert(points, stop)
				for i = 1, #points - 1 do
					-- a helper is 2 studs wide: 1 stud clear of their side
					expect(nearestToBar(points[i], points[i + 1]) >= 2 - 1e-6).to.equal(true)
				end
				-- they stop SHORT_OF in front of the owner
				local gap = Vector3.new(owner.X - stop.X, 0, owner.Z - stop.Z).Magnitude
				expect(math.abs(gap - HelperFetchRules.SHORT_OF) < 1e-6).to.equal(true)
				expect(TrailRules.room(stop)).to.equal("lobby")
			end
		end)

		it(
			"walks straight when the stand is not behind the counter or the owner not in the lobby",
			function()
				local via = HelperReturnRules.route(
					Vector3.new(-12, 0.5, -5),
					Vector3.new(-15, 0.5, -9.5),
					nil
				)
				expect(#via).to.equal(0)
				local street = HelperReturnRules.route(
					Vector3.new(14, 0.5, 26),
					Vector3.new(-5, 0.5, -30),
					nil
				)
				expect(#street).to.equal(0)
			end
		)

		it("turns the walk with a plot on the town ring", function()
			local frame: HelperFetchRules.Frame =
				{ pivot = Vector3.new(100, 0, 50), yaw = math.pi / 3 }
			local fromLocal, ownerLocal = Vector3.new(14, 0.5, 26), Vector3.new(-12, 0.5, -9.5)
			local via, stop = HelperReturnRules.routeOn(
				frame,
				HelperFetchRules.toWorld(frame, fromLocal),
				HelperFetchRules.toWorld(frame, ownerLocal),
				nil
			)
			local plainVia, plainStop = HelperReturnRules.route(fromLocal, ownerLocal, nil)
			expect(#via).to.equal(#plainVia)
			expect((HelperFetchRules.toPlot(frame, stop) - plainStop).Magnitude < 1e-4).to.equal(
				true
			)
		end)

		it("takes owed walk seconds off the next wash, at most half of it", function()
			local seconds, left = HelperReturnRules.shorten(20, 3)
			expect(seconds).to.equal(17)
			expect(left).to.equal(0)
			seconds, left = HelperReturnRules.shorten(10, 8)
			expect(seconds).to.equal(5)
			expect(left).to.equal(3)
			seconds, left = HelperReturnRules.shorten(10, 0 / 0)
			expect(seconds).to.equal(10)
			expect(left).to.equal(0)
		end)
	end)

	describe("CounterRules.backWait (backClear, issue 3344)", function()
		it("waits for the one who stepped up to leave the returning customer's place", function()
			local mat = Vector3.new(0, 0.5, -3.4)
			-- they had nearly reached place 1 and walk back to place 2, 4.2 studs away at 6.5 a second
			local mover: CounterRules.Mover = {
				from = Vector3.new(0.3, 0.5, -3.4),
				to = Vector3.new(4.2, 0.5, -3.4),
				seconds = 3.9 / 6.5,
			}
			local wait = CounterRules.backWait(mat, { mover }, WalkRules.eased)
			expect(wait > 0).to.equal(true)
			expect(wait <= mover.seconds + CounterRules.BACK_STEP).to.equal(true)
			-- by then they are clear
			local share = WalkRules.eased(math.min(wait / mover.seconds, 1), mover.seconds)
			local at = mover.from:Lerp(mover.to, share)
			expect((at - mat).Magnitude >= CounterRules.BACK_CLEAR - 1e-6).to.equal(true)
		end)

		it("does not wait when nobody is in the way, and never past BACK_MAX", function()
			local mat = Vector3.new(0, 0.5, -3.4)
			local far: CounterRules.Mover = {
				from = Vector3.new(8.4, 0.5, -3.4),
				to = Vector3.new(12.6, 0.5, -3.4),
				seconds = 0.65,
			}
			expect(CounterRules.backWait(mat, { far }, nil)).to.equal(0)
			expect(CounterRules.backWait(mat, {}, nil)).to.equal(0)
			local stuck: CounterRules.Mover = { from = mat, to = mat, seconds = 0 }
			expect(CounterRules.backWait(mat, { stuck }, nil)).to.equal(CounterRules.BACK_MAX)
		end)
	end)
end
