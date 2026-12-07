--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ArrivalRules = require(Shared:WaitForChild("ArrivalRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local CounterRules = require(Shared:WaitForChild("CounterRules"))

	local function all(_flag: string): boolean
		return true
	end

	-- A counter as SpaService keeps it: `line` cats waiting, `where` the next cat ("door", "arms" or nil), `size`
	-- places. One look at the clock, as SpaService's queueFor takes it (it asks again right after a customer joins,
	-- which starts the next count); true when somebody walked in.
	local function look(
		clock: ArrivalRules.Clock,
		now: number,
		line: number,
		where: string?,
		size: number,
		seconds: number
	): boolean
		local room = CounterRules.waiting(size, where, true)
		local joined = false
		if line < room and ArrivalRules.may(clock, now, seconds) then
			joined = true
			line += 1
			if line < room then
				expect(ArrivalRules.may(clock, now, seconds)).to.equal(false) -- never two at once
			end
		end
		if line >= room then
			ArrivalRules.full(clock)
		end
		return joined
	end

	describe("ArrivalRules", function()
		it(
			"lets the visit's first customer in at once, then nobody the moment a place is free",
			function()
				local clock = ArrivalRules.new()
				expect(ArrivalRules.may(clock, 100, 12)).to.equal(true)
				expect(ArrivalRules.may(clock, 100, 12)).to.equal(false) -- the count starts
				expect(ArrivalRules.may(clock, 105, 12)).to.equal(false)
				expect(ArrivalRules.may(clock, 111.9, 12)).to.equal(false)
				expect(ArrivalRules.may(clock, 112, 12)).to.equal(true)
				expect(ArrivalRules.may(clock, 112, 12)).to.equal(false) -- and again for the next
				expect(ArrivalRules.may(clock, 124, 12)).to.equal(true)
			end
		)

		it("fills an empty counter slowly: three places take two waits", function()
			local clock = ArrivalRules.new()
			local line, joins = 0, {}
			for now = 0, 30 do
				if look(clock, now, line, nil, 3, 12) then
					line += 1
					table.insert(joins, now)
				end
			end
			expect(#joins).to.equal(3)
			expect(joins[1]).to.equal(0)
			expect(joins[2]).to.equal(12)
			expect(joins[3]).to.equal(24)
		end)

		it("never fills a place at once after a long full counter", function()
			local clock = ArrivalRules.new()
			expect(look(clock, 0, 0, nil, 1, 8)).to.equal(true)
			for now = 1, 500 do
				expect(look(clock, now, 1, nil, 1, 8)).to.equal(false) -- full the whole time
			end
			-- the cat is washed: its place is free at 501
			expect(look(clock, 501, 0, nil, 1, 8)).to.equal(false)
			expect(look(clock, 508, 0, nil, 1, 8)).to.equal(false)
			expect(look(clock, 509, 0, nil, 1, 8)).to.equal(true)
		end)

		it("drops a count that began before the counter was full again", function()
			local clock = ArrivalRules.new()
			ArrivalRules.may(clock, 0, 8)
			expect(ArrivalRules.may(clock, 10, 8)).to.equal(false) -- a free place: the count starts at 10
			ArrivalRules.full(clock) -- full again at 11 with nobody new
			expect(ArrivalRules.left(clock, 11, 8)).to.equal(nil)
			expect(ArrivalRules.may(clock, 100, 8)).to.equal(false) -- free much later: the count starts over
			expect(ArrivalRules.left(clock, 103, 8)).to.equal(5)
			expect(ArrivalRules.may(clock, 108, 8)).to.equal(true)
		end)

		it("gives nobody new for 20 takes and put backs in a row (issue 1930's test)", function()
			local clock = ArrivalRules.new()
			local size, line = 4, 0
			local now = 0
			-- the counter fills: a cat at the door and three behind it
			local where: string? = "door"
			while line < 3 do
				if look(clock, now, line, where, size, 8) then
					line += 1
				end
				now += 1
			end
			local joined = 0
			for _ = 1, 20 do
				where = "arms" -- taken: its place is kept
				for _ = 1, 3 do
					now += 1
					if look(clock, now, line, where, size, 8) then
						joined += 1
					end
				end
				where = "door" -- put back
				for _ = 1, 3 do
					now += 1
					if look(clock, now, line, where, size, 8) then
						joined += 1
					end
				end
			end
			expect(joined).to.equal(0)
			expect(ArrivalRules.left(clock, now, 8)).to.equal(nil) -- and the clock never started
		end)

		it("keeps two arrivals at least the wait apart however fast places empty", function()
			local clock = ArrivalRules.new()
			local last: number? = nil
			local shortest = math.huge
			for tick = 0, 2000 do
				local now = tick / 4
				if look(clock, now, 0, nil, 6, 8) then -- a counter that is always empty
					if last then
						shortest = math.min(shortest, now - last)
					end
					last = now
				end
			end
			expect(shortest >= 8).to.equal(true)
		end)

		it("waits 12 seconds, one less for each tub and the Cafe Corner, never under 8", function()
			expect(ArrivalRules.seconds(0)).to.equal(12)
			expect(ArrivalRules.seconds(3)).to.equal(9)
			expect(ArrivalRules.seconds(4)).to.equal(8)
			expect(ArrivalRules.seconds(9)).to.equal(8)
			expect(ArrivalRules.seconds(-2)).to.equal(12)
			expect(BuildRules.arrivalSeconds({}, all)).to.equal(12)
			local tubs: { [string]: boolean } = {}
			for _, id in BuildRules.TUBS do
				tubs[id] = true
			end
			expect(BuildRules.arrivalSeconds(tubs, all)).to.equal(12 - #BuildRules.TUBS)
			expect(BuildRules.arrivalSeconds(tubs, all) >= ArrivalRules.MIN).to.equal(true)
			-- always slower than the old refill, so the clock is the limit
			expect(BuildRules.arrivalSeconds(tubs, all) > BuildRules.refillSeconds(tubs, all)).to.equal(
				true
			)
		end)
	end)
end
