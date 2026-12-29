--!strict
-- PerfumeBeatRules (switch perfumeBeat, issue 4730): the perfume's circles, what a press is worth, where the circles
-- go on the screen, the bonus and the star, and what the server believes.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local CatRules = require(ReplicatedStorage.Shared.CatRules)
	local Rules = require(ReplicatedStorage.Shared.PerfumeBeatRules)
	local MetRules = require(ReplicatedStorage.Shared.MetRules)

	local function run(
		offsets: { [number]: number },
		first: boolean?,
		quick: boolean?
	): (number, number, number)
		local playing = Rules.newRun(first == true, quick == true)
		local t = 0
		local pressed: { [number]: boolean } = {}
		while not Rules.done(playing, t) do
			for index, off in offsets do
				if not pressed[index] and t >= Rules.moment(index, playing.lead) + off - 1e-9 then
					pressed[index] = true
					Rules.press(playing, index, t)
				end
			end
			Rules.expire(playing, t)
			t += 0.01
			expect(t < 20).to.equal(true) -- the step always ends
		end
		local perfect, good = Rules.tally(playing)
		return perfect, good, t
	end

	describe("PerfumeBeatRules (perfumeBeat)", function()
		it("judges a press by how near the moment it is", function()
			expect(Rules.judge(0)).to.equal("perfect")
			expect(Rules.judge(-0.15)).to.equal("perfect")
			expect(Rules.judge(0.15)).to.equal("perfect")
			expect(Rules.judge(-0.2)).to.equal("good")
			expect(Rules.judge(0.35)).to.equal("good")
			expect(Rules.judge(-0.5)).to.equal("miss")
			expect(Rules.judge(0.5)).to.equal("miss")
			expect(Rules.judge(-0.7)).to.equal(nil) -- far too soon: let go, the circle can still be hit
			expect(Rules.judge(0 / 0)).to.equal(nil)
		end)

		it("ends by itself with no press at all, and pays nothing", function()
			local perfect, good, seconds = run({})
			expect(perfect + good).to.equal(0)
			expect(seconds < 7).to.equal(true)
			expect(Rules.bonus(100, Rules.share(perfect, good))).to.equal(0)
			local first = select(3, run({}, true))
			expect(first > seconds).to.equal(true)
			expect(first < 8.5).to.equal(true)
		end)

		it(
			"(perfumeQuick) shows the first circle at once, and plays the same from there",
			function()
				local known = Rules.newRun(false, true)
				expect(Rules.open(known, 1, 0)).to.equal(true)
				expect(Rules.open(Rules.newRun(false, false), 1, 0)).to.equal(false)
				-- met for the first time: a moment for the pointer tip, still sooner than before
				local met = Rules.newRun(true, true)
				expect(met.lead > known.lead).to.equal(true)
				expect(Rules.open(met, 1, 0.5)).to.equal(true)
				local perfect, _, seconds = run({ 0, 0, 0, 0, 0 }, false, true)
				expect(perfect).to.equal(Rules.COUNT)
				expect(select(3, run({ 0, 0, 0, 0, 0 })) - seconds > 1).to.equal(true)
				-- and it ends soon after the last hit
				expect(seconds - Rules.moment(Rules.COUNT, known.lead) < 0.35).to.equal(true)
			end
		)

		it("counts each circle once, however often it is pressed", function()
			local perfect, good = run({ 0, 0.2, -0.3, 0.1, 0 })
			expect(perfect).to.equal(3)
			expect(good).to.equal(2)
			local playing = Rules.newRun(false, false)
			local at = Rules.moment(1, playing.lead)
			expect(Rules.press(playing, 1, at - 0.7)).to.equal(nil)
			expect(Rules.press(playing, 1, at)).to.equal("perfect")
			expect(Rules.press(playing, 1, at)).to.equal(nil)
			expect((Rules.tally(playing))).to.equal(1)
		end)

		it("gives a controller the circle whose moment is next", function()
			local playing = Rules.newRun(false, false)
			expect(Rules.next(playing, 0)).to.equal(nil)
			expect(Rules.next(playing, Rules.LEAD - 0.05)).to.equal(1) -- the second is up too
			expect(Rules.open(playing, 2, Rules.LEAD - 0.05)).to.equal(true)
			Rules.press(playing, 1, Rules.LEAD)
			expect(Rules.next(playing, Rules.LEAD + 0.05)).to.equal(2)
		end)

		it("takes a press on or just beside a circle, never one far off", function()
			local playing = Rules.newRun(false, false)
			local spots = { Vector2.new(100, 100), Vector2.new(300, 100) }
			expect(Rules.under(playing, Rules.LEAD, Vector2.new(120, 110), spots, 60)).to.equal(1)
			expect(Rules.under(playing, Rules.LEAD, Vector2.new(138, 100), spots, 60)).to.equal(1)
			expect(Rules.under(playing, Rules.LEAD, Vector2.new(200, 100), spots, 60)).to.equal(nil)
			expect(Rules.under(playing, Rules.LEAD, Vector2.new(300, 100), spots, 60)).to.equal(2)
			expect(Rules.under(playing, 0, Vector2.new(100, 100), spots, 60)).to.equal(nil)
		end)

		it("pays by the hits, never more than the most", function()
			local best = Rules.bonus(200, Rules.share(5, 0))
			expect(best).to.equal(40)
			expect(Rules.bonus(200, Rules.share(0, 5))).to.equal(20)
			expect(Rules.bonus(200, Rules.share(3, 2))).to.equal(32)
			expect(Rules.bonus(4, Rules.share(0, 1))).to.equal(1)
			expect(Rules.bonus(0, 1)).to.equal(0)
			expect(Rules.bonus(200, 7)).to.equal(best)
			expect(Rules.bonus(200, 0 / 0)).to.equal(0)
			expect(Rules.share(99, 99)).to.equal(1)
		end)

		it("believes no made up result", function()
			local late = 60
			local function allowed(perfect: any, good: any, elapsed: number): string
				local a, b = Rules.allowed(perfect, good, elapsed)
				return `{a} {b}`
			end
			expect(allowed(5, 0, late)).to.equal("5 0")
			expect(allowed(2, 2, late)).to.equal("2 2")
			for _, bad in { 6, -1, 0.5, 0 / 0, math.huge, "5", {}, true } :: { any } do
				expect(allowed(bad, 0, late)).to.equal("nil nil")
				expect(allowed(0, bad, late)).to.equal("nil nil")
			end
			expect(allowed(nil, nil, late)).to.equal("nil nil")
			expect(allowed(5, 5, late)).to.equal("nil nil")
			-- sent sooner than the circles can have passed
			expect(allowed(5, 0, 0)).to.equal("0 0")
			expect(allowed(5, 0, Rules.QUICK_LEAD + 0.2)).to.equal("2 0")
			expect(allowed(1, 4, Rules.QUICK_LEAD + 0.2)).to.equal("1 1")
			-- an honest perfect run always counts in full
			expect(allowed(5, 0, Rules.moment(5, Rules.LEAD))).to.equal("5 0")
			expect(allowed(5, 0, Rules.moment(5, Rules.QUICK_LEAD))).to.equal("5 0")
		end)

		it(
			"wins back one missed star at four fifths, never the fifth and never a cheat's",
			function()
				local function stars(earned: { boolean }, share: number, real: boolean): string
					local out, won = Rules.winBack(earned, share, real)
					local text = ""
					for _, on in out do
						text ..= if on then "1" else "0"
					end
					return text .. (if won then "+" else "")
				end
				expect(stars({ true, false, false, true, false }, 0.8, true)).to.equal("11010+")
				expect(stars({ true, true, true, false, false }, 1, true)).to.equal("11110+")
				expect(stars({ true, true, true, true, false }, 1, true)).to.equal("11110")
				expect(stars({ true, false, true, true, false }, 0.7, true)).to.equal("10110")
				expect(stars({ true, false, false, false, false }, 1, false)).to.equal("10000")
				local mine = { true, false, true, true, false }
				Rules.winBack(mine, 1, true)
				expect(mine[2]).to.equal(false)
			end
		)

		it("has the step on the same cats as before", function()
			local function on(flag: string): boolean
				return flag == "rareSteps"
			end
			local epic, common = "LilacCloud", CatRules.ROSTER.Common[1]
			expect(Rules.stepFor(epic, nil, false, false, on)).to.equal(true)
			expect(Rules.stepFor(epic, nil, false, true, on)).to.equal(false) -- a new player's first customer
			expect(Rules.stepFor(common, nil, false, false, on)).to.equal(false)
			expect(Rules.stepFor(epic, nil, true, false, on)).to.equal(false) -- the kitten
			expect(Rules.stepFor(epic, nil, false, false, function()
				return false
			end)).to.equal(false)
		end)

		it("keeps every circle inside the screen, off the buttons and apart", function()
			local none = function(): boolean
				return false
			end
			local any = function(): boolean
				return true
			end
			local min, max = Vector2.new(10, 40), Vector2.new(560, 310)
			local zones = {
				{ min = Vector2.new(10, 40), max = Vector2.new(120, 310) },
				{ min = Vector2.new(440, 180), max = Vector2.new(560, 310) },
			}
			local side = Rules.side(0.5)
			expect(side >= 44).to.equal(true)
			for _, onCat in { none, any } do
				for set = 1, 6 do
					local before: { Vector2 } = {}
					for index = 1, Rules.COUNT do
						local at = Rules.place(
							index,
							set,
							Vector2.new(60, 20),
							Vector2.new(520, 330),
							side,
							min,
							max,
							zones,
							before,
							onCat
						)
						expect(Rules.clear(at, side, min, max, zones)).to.equal(true)
						local last = before[#before]
						if last then
							expect((at - last).Magnitude >= side).to.equal(true)
						end
						table.insert(before, at)
					end
				end
			end
		end)

		it("uses at least four places on a small cat on a phone", function()
			-- the iPhone 13 of the Studio look: he is about two circles wide and two and a half high
			local low, high = Vector2.new(330, 120), Vector2.new(440, 262)
			local function onCat(at: Vector2): boolean
				return at.X >= low.X and at.X <= high.X and at.Y >= low.Y and at.Y <= high.Y
			end
			for set = 1, 6 do
				local places: { Vector2 } = {}
				local different = 0
				for index = 1, Rules.COUNT do
					local at = Rules.place(
						index,
						set,
						low,
						high,
						56,
						Vector2.new(50, 60),
						Vector2.new(800, 380),
						{},
						places,
						onCat
					)
					expect(onCat(at)).to.equal(true)
					local new = true
					for _, used in places do
						new = new and (at - used).Magnitude >= 19
					end
					different += if new then 1 else 0
					table.insert(places, at)
				end
				expect(different >= 4).to.equal(true)
			end
		end)

		it("closes the ring on the moment, and stands still for Reduced Motion", function()
			expect(Rules.ring(-Rules.SHOW, false)).to.equal(Rules.RING_FROM)
			expect(Rules.ring(0, false)).to.equal(1)
			expect(Rules.ring(-1, true)).to.equal(Rules.ring(0, true))
			expect(Rules.look(-1)).to.equal("wait")
			expect(Rules.look(-0.3)).to.equal("good")
			expect(Rules.look(0)).to.equal("perfect")
		end)

		it("is an id the save keeps, and says the hits on the card", function()
			expect(MetRules.clean(Rules.STEP_ID)).to.equal(Rules.STEP_ID)
			expect(Rules.line(4)).to.equal("Perfume beat 4/5")
			expect(Rules.line(99)).to.equal("Perfume beat 5/5")
		end)
	end)
end
