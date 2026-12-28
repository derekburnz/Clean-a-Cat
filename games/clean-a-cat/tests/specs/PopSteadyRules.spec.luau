--!strict
return function()
	local R = require(
		game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PopSteadyRules")
	) :: any

	-- how often a curve turns round between its first frame and `to` seconds
	local function turns(curve: (number) -> number, to: number): number
		local count, last, way = 0, curve(0), 0
		for t = 1 / 120, to, 1 / 120 do
			local now = curve(t)
			local step = if now > last + 1e-6 then 1 elseif now < last - 1e-6 then -1 else 0
			if step ~= 0 then
				if way ~= 0 and step ~= way then
					count += 1
				end
				way = step
			end
			last = now
		end
		return count
	end

	-- every letter 10 px wide
	local function measure(line: string): number
		return #line * 10
	end

	describe("PopSteadyRules", function()
		it("grows the card and the item once past their size and never back under it", function()
			local curves: { (number) -> number } = { R.cardScale, R.itemScale }
			for _, curve in curves do
				expect(turns(curve, 0.6)).to.equal(1)
				expect(curve(0) < 1).to.equal(true)
				expect(curve(0.6)).to.equal(1)
			end
			for t = R.PEAK_AT, 0.6, 0.01 do
				expect(R.cardScale(t) >= 1).to.equal(true)
			end
			for t = R.ITEM_PEAK_AT, 0.6, 0.01 do
				expect(R.itemScale(t) >= 1).to.equal(true)
			end
		end)

		it("moves the rays, the rarity word and a late button's room one way only", function()
			expect(turns(R.raysScale, 0.6)).to.equal(0)
			expect(R.raysScale(1)).to.equal(1)
			expect(turns(R.raysTurn, 1)).to.equal(0)
			expect(turns(R.wordScale, 1)).to.equal(0)
			expect(R.wordScale(0)).to.equal(R.WORD_FROM)
			expect(R.wordScale(1)).to.equal(1)
			expect(turns(R.open, 0.5)).to.equal(0)
			expect(R.open(0)).to.equal(0)
			expect(R.open(R.OPEN)).to.equal(1)
		end)

		it("keeps words on one line when they fit", function()
			local lines = R.lines("+50 coins!", 100, measure)
			expect(#lines).to.equal(1)
			expect(lines[1]).to.equal("+50 coins!")
			expect(#R.lines("", 100, measure)).to.equal(0)
		end)

		it("breaks long words evenly, never over the room", function()
			local lines = R.lines("+1500 coins and 2 Bubble Shampoo!", 290, measure)
			expect(#lines).to.equal(2)
			expect(table.concat(lines, " ")).to.equal("+1500 coins and 2 Bubble Shampoo!")
			for _, line in lines do
				expect(measure(line) <= 290).to.equal(true)
			end
			expect(math.abs(#lines[1] - #lines[2]) <= 8).to.equal(true)
		end)

		it("plans for the smallest phone until the screen's size is known", function()
			expect(R.known(Vector2.new(1, 1))).to.equal(false)
			expect(R.known(Vector2.new(705, 338))).to.equal(true)
			expect(R.screen(Vector2.new(1, 1))).to.equal(Vector2.new(705, 338))
			expect(R.screen(Vector2.zero)).to.equal(Vector2.new(705, 338))
			expect(R.screen(Vector2.new(844, 390))).to.equal(Vector2.new(844, 390))
			expect(R.screen(Vector2.new(1366, 768))).to.equal(Vector2.new(1366, 768))
		end)

		it("keeps a count with its thing", function()
			for room = 130, 400, 10 do
				for _, line in
					R.lines("+1500 coins, 2 Bubble Shampoo and a Garden Crate", room, measure)
				do
					expect(string.match(line, "%s2$")).to.equal(nil)
				end
			end
		end)

		it("measures words wider than they draw at any size of the card", function()
			for _, added in { 0, 4, 14 } do
				for t = 0, 0.3, 0.01 do
					local k = R.cardScale(t)
					local drawn = math.floor(30 * k + added + 0.5) / k
					expect(R.measureSize(30, added) >= drawn).to.equal(true)
				end
			end
		end)

		it("shrinks the picture only when the card is too tall", function()
			expect(R.pictureSide(120, 300, 320, 1.4)).to.equal(120)
			expect(R.pictureSide(120, 334, 320, 1.4)).to.equal(110)
			expect(R.pictureSide(120, 900, 320, 1.4) >= 60).to.equal(true)
		end)
	end)
end
