--!strict
-- WashThoroughRules (washThorough, issue 5160): the sides and spots of Foam up and the rinse.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("WashThoroughRules")) :: any
	local ScrubRules = require(Shared:WaitForChild("ScrubRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	local LIMIT = { show = 1, grace = 1 }
	local function side(points: { Vector3 }): { any }
		local out = {}
		for _, at in points do
			table.insert(out, { at = at, out = Vector3.zAxis, done = 0 })
		end
		return out
	end

	describe("WashThoroughRules (washThorough, issue 5160)", function()
		it("ships behind a switch that starts off, and only when the server says so", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
			local function all(): boolean
				return true
			end
			expect(Rules.on(all, true)).to.equal(true)
			expect(Rules.on(all, false)).to.equal(false)
			expect(Rules.on(function(flag: string): boolean
				return flag ~= "washMeter"
			end, true)).to.equal(false)
		end)

		it("leaves a new save's first three cats, Suds among them, as they were", function()
			expect(Rules.long(0, {})).to.equal(false) -- the first customer
			expect(Rules.long(5, { 1 })).to.equal(false) -- the second
			expect(Rules.long(10, { 2, 2 })).to.equal(true)
			expect(Rules.long(6, { nil, 2 })).to.equal(true)
			expect(Rules.long(10, {})).to.equal(true) -- no counter on: the stars alone
			expect(Rules.long(500, { "x" })).to.equal(true)
		end)

		it("asks less with each level of the Sponge", function()
			for _, list in { Rules.SCRUB_TIMES, Rules.FOAM_STUDS } do
				expect(list[1] > list[2] and list[2] > list[3]).to.equal(true)
			end
			expect(Rules.SCRUB_TIMES[1]).to.equal(1.5)
			expect(Rules.rinseReach(1) < Rules.rinseReach(1.3)).to.equal(true)
			expect(Rules.rinseReach(9)).to.equal(Rules.RINSE_FAR)
			expect(Rules.timesOf(Rules.SCRUB_TIMES, 9)).to.equal(Rules.SCRUB_TIMES[3])
		end)

		it("asks for less foam in a save's first visit only (foamFirst, issue 5331)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FIRST_FLAG]).to.equal(true)
			local function on(flag: string): boolean
				return flag == Rules.FIRST_FLAG
			end
			local function off(): boolean
				return false
			end
			expect(Rules.foamStuds(on, 1, 1)).to.equal(1.6)
			expect(Rules.foamStuds(on, 1, 2)).to.equal(1.05)
			for level = 1, 3 do
				expect(Rules.foamStuds(on, 2, level)).to.equal(Rules.FOAM_STUDS[level])
				expect(Rules.foamStuds(off, 1, level)).to.equal(Rules.FOAM_STUDS[level])
			end
			expect(Rules.FOAM_STUDS[1]).to.equal(2.6) -- the longer foam Derek asked for stays from the second visit
		end)

		it("works the spots in reach, not those out of it", function()
			local state = Rules.newState(0)
			state.sides[1] =
				side({ Vector3.new(0, 0, 0), Vector3.new(0, 0.5, 0), Vector3.new(0, 3, 0) })
			local worked = Rules.work(state, Vector3.zero, 1, 2, 1, LIMIT, 0.1)
			expect(#worked).to.equal(2)
			expect(state.sides[1][3].done).to.equal(0)
			Rules.work(state, Vector3.zero, 1, 2, 1, LIMIT, 0.1)
			expect(Rules.sideDone(state)).to.equal(false)
			expect(math.abs(Rules.fill(state) - 2 / 3 / 4) < 1e-6).to.equal(true)
		end)

		it(
			"always ends, also for a hand that never moves: the reach grows with the work on a side",
			function()
				local state = Rules.newState(0)
				local steps = 0
				for number = 1, Rules.SIDES do
					state.sides[number] = side({ Vector3.new(9, 9, 9), Vector3.new(-9, 9, 9) })
					while not Rules.sideDone(state) do
						Rules.work(state, Vector3.zero, 1, 2, 1, LIMIT, 0.1)
						steps += 1
						assert(steps < 4000, "stuck")
					end
					expect(Rules.next(state)).to.equal(number < Rules.SIDES)
				end
				expect(Rules.fill(state)).to.equal(1)
				expect(steps > Rules.SIDES * 200 and steps < Rules.SIDES * 800).to.equal(true)
			end
		)

		it("counts a hand that stays on one spot for less, and shows it where to go", function()
			local function took(way: number): (number, any)
				local state = Rules.newState(0)
				state.sides[1] = side({ Vector3.zero })
				local steps = 0
				while not Rules.sideDone(state) do
					steps += 1
					Rules.work(
						state,
						Vector3.new(steps % 2 * way, 0, 0),
						1,
						20,
						1,
						{ show = 1, grace = 9 },
						0.1
					)
				end
				return steps, state
			end
			local held, state = took(0.1)
			expect(held > took(0.9) * 1.5).to.equal(true)
			expect(state.miss > 1).to.equal(true)
			-- and he is still a held spot on the next side, when the hand did not move as he turned
			Rules.next(state)
			state.sides[2] = side({ Vector3.zero })
			Rules.work(state, Vector3.new(3, 0, 0), 1, 20, 4, LIMIT, 0.1)
			Rules.work(state, Vector3.new(3, 0, 0), 1, 20, 4, LIMIT, 0.1)
			expect(state.sides[2][1].done < 0.03).to.equal(true)
		end)

		it("is never done with a side it has not looked at", function()
			local state = Rules.newState(0)
			expect(Rules.sideDone(state)).to.equal(false)
			expect(#Rules.work(state, Vector3.zero, 1, 1, 1, LIMIT, 0.1)).to.equal(0)
		end)

		it("ignores bad amounts", function()
			local state = Rules.newState(0)
			state.sides[1] = side({ Vector3.zero })
			for _, amount in { 0 / 0, -1, 0 } do
				expect(#Rules.work(state, Vector3.zero, amount, 1, 1, LIMIT, 0.1)).to.equal(0)
			end
			expect(state.sides[1][1].done).to.equal(0)
		end)

		it("turns him to the side in hand from wherever he stands", function()
			local front = Vector3.new(0.3, 0, -1).Unit
			local function spin(v: Vector3, yaw: number): Vector3
				local c, sn = math.cos(yaw), math.sin(yaw)
				return Vector3.new(v.X * c + v.Z * sn, v.Y, v.Z * c - v.X * sn)
			end
			for number = 1, Rules.SIDES do
				for degrees = 0, 330, 30 do
					local look = spin(front, math.rad(degrees))
					local now = spin(look, Rules.yawNeeded(look, front, number))
					expect(Rules.yawNeeded(now, front, number)).to.equal(0)
					expect(now:Dot(spin(front, (number - 1) * math.pi / 2)) > 0.999).to.equal(true)
				end
			end
		end)

		it("spreads its spots, the highest first, and copes with too few", function()
			local points = {
				Vector3.new(0, 0, 0),
				Vector3.new(0, 2, 0),
				Vector3.new(0.1, 1.9, 0),
				Vector3.new(1, 1, 0),
			}
			local picked = Rules.spread(points, 3)
			expect(picked[1]).to.equal(2)
			expect(picked[2]).to.equal(1)
			expect(picked[3]).to.equal(4)
			expect(#Rules.spread({ Vector3.zero, Vector3.zero }, 4)).to.equal(1)
			expect(#Rules.spread({}, 4)).to.equal(0)
		end)

		it(
			"points at one bare spot until work counts, then at the next (foamPoint, issue 5390)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[Rules.POINT_FLAG]).to.equal(true)
				local state = Rules.newState(0)
				expect(Rules.aim(state, Vector3.zero)).to.equal(nil) -- the side's spots are not known yet
				state.sides[1] = side({ Vector3.zero, Vector3.new(3, 0, 0), Vector3.new(6, 0, 0) })
				state.sides[2] = side({ Vector3.zero, Vector3.new(3, 0, 0) })
				state.sides[1][1].done = 1
				expect(Rules.aim(state, Vector3.zero)).to.equal(2)
				expect(Rules.aim(state, Vector3.new(6, 0, 0))).to.equal(2) -- no hop to where the hand went
				Rules.work(state, Vector3.new(6, 0, 0), 0.1, 1, 0.5, LIMIT, 0.1)
				expect(Rules.aim(state, Vector3.new(6, 0, 0))).to.equal(3)
				state.sides[1][3].done = 1
				expect(Rules.aim(state, Vector3.new(6, 0, 0))).to.equal(2)
				state.sides[1][2].done = 1
				expect(Rules.aim(state, Vector3.zero)).to.equal(nil)
				Rules.next(state)
				expect(Rules.aim(state, Vector3.zero)).to.equal(1)
			end
		)

		it("keeps spots apart when asked, with fewer of them (sprayClears, issue 5404)", function()
			local points = { Vector3.new(0, 1, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.7, 0) }
			expect(#Rules.spread(points, 4)).to.equal(3)
			expect(#Rules.spread(points, 4, Rules.APART)).to.equal(2)
			expect(#Rules.spread({ Vector3.zero, Vector3.xAxis * 0.1 }, 4, Rules.APART)).to.equal(1)
		end)
		it("gives each place on him one side (spotsFoam, issue 5391)", function()
			local up = Vector3.yAxis
			expect(Rules.sideOf(Vector3.new(0.9, 0, -1), -Vector3.zAxis)).to.equal(1)
			expect(Rules.sideOf(Vector3.new(1, 0, -1.2), Vector3.xAxis)).to.equal(2)
			expect(Rules.sideOf(Vector3.new(0, 1, 1), up)).to.equal(3)
			expect(Rules.sideOf(Vector3.new(-1, 1, 0.5), up)).to.equal(4)
		end)
		it("asks more of spots that lie together (spotsFoam, issue 5391)", function()
			local load = Rules.LOAD
			expect(Rules.loadOf({ Vector3.zero, Vector3.xAxis * 3 })).to.equal(1)
			expect(Rules.loadOf({ Vector3.zero, Vector3.xAxis * load.span / 2 })).to.equal(2)
			expect(Rules.loadOf({ Vector3.zero })).to.equal(load.most)
			local state = Rules.newState(0)
			state.sides[1] = { { at = Vector3.zero, out = Vector3.zAxis, done = 0, load = 2 } }
			Rules.work(state, Vector3.zero, 1, 1, 1, Rules.FOAM_MISS, 0.05)
			expect(state.sides[1][1].done).to.equal(0.5)
			expect(Rules.again(state, 0).sides[1][1].load).to.equal(2)
		end)
		it("rinses the same spots again from the front", function()
			local state = Rules.newState(0)
			state.sides[1] = side({ Vector3.zero })
			state.sides[1][1].done = 1
			state.side = 4
			local again = Rules.again(state, 5)
			expect(again.side).to.equal(1)
			expect(again.at).to.equal(5)
			expect(again.sides[1][1].done).to.equal(0)
			expect(state.sides[1][1].done).to.equal(1)
		end)

		it("takes one patch of mud off at a time (ScrubRules.clear)", function()
			local scrub = ScrubRules.newState(3)
			expect(ScrubRules.clear(scrub, 2)).to.equal(true)
			expect(ScrubRules.clear(scrub, 2)).to.equal(false)
			expect(ScrubRules.clear(scrub, 9)).to.equal(false)
			expect(scrub.clearedCount).to.equal(1)
		end)
	end)
end
