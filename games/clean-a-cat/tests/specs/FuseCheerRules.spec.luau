--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local FuseCheerRules =
		require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FuseCheerRules"))

	describe("FuseCheerRules.pick (fuseCheer, issue 3886)", function()
		it("shows one fuse as one pet", function()
			local out = FuseCheerRules.pick({ { id = 7, kind = "Clover", star = 2 } })
			expect(#out).to.equal(1)
			expect(out[1].kind).to.equal("Clover")
			expect(out[1].star).to.equal(2)
		end)
		it("shows a pet told twice once, at its highest star", function()
			local out = FuseCheerRules.pick({
				{ id = 7, kind = "Clover", star = 2 },
				{ id = 7, kind = "Clover", star = 3 },
			})
			expect(#out).to.equal(1)
			expect(out[1].star).to.equal(3)
		end)
		it("puts the highest star first and keeps the order told among equals", function()
			local out = FuseCheerRules.pick({
				{ id = 1, kind = "Clover", star = 2 },
				{ id = 2, kind = "Midas", star = 4 },
				{ id = 3, kind = "Ooze", star = 2 },
			})
			expect(out[1].id).to.equal(2)
			expect(out[2].id).to.equal(1)
			expect(out[3].id).to.equal(3)
		end)
		it("never shows more than MOST pets in one moment", function()
			local told = {}
			for id = 1, 9 do
				table.insert(told, { id = id, kind = "Clover", star = 2 })
			end
			expect(#FuseCheerRules.pick(told)).to.equal(FuseCheerRules.MOST)
		end)
		it("shows nothing for nothing", function()
			expect(#FuseCheerRules.pick({})).to.equal(0)
		end)
	end)

	describe("FuseCheerRules.cardAt and starAt", function()
		it("hides a card until its turn, one STAGGER after the one before", function()
			local _, shown = FuseCheerRules.cardAt(-0.01, 1)
			expect(shown).to.equal(false)
			_, shown = FuseCheerRules.cardAt(0, 1)
			expect(shown).to.equal(true)
			_, shown = FuseCheerRules.cardAt(FuseCheerRules.STAGGER * 0.5, 2)
			expect(shown).to.equal(false)
			_, shown = FuseCheerRules.cardAt(FuseCheerRules.STAGGER, 2)
			expect(shown).to.equal(true)
		end)
		it("swings a card a little past its size and settles it at 1", function()
			local most = 0
			for step = 0, 100 do
				local size = FuseCheerRules.cardAt(step / 100 * FuseCheerRules.POP, 1)
				most = math.max(most, size)
			end
			expect(most > 1).to.equal(true)
			expect(most <= FuseCheerRules.POP_OVER + 1e-9).to.equal(true)
			local size = FuseCheerRules.cardAt(FuseCheerRules.POP, 1)
			expect(size).to.equal(1)
			size = FuseCheerRules.cardAt(10, 3)
			expect(size).to.equal(1)
		end)
		it("lands the new star after its card is in, from big to its own size", function()
			local size, shown = FuseCheerRules.starAt(FuseCheerRules.STAR_AT - 0.01, 1)
			expect(shown).to.equal(false)
			size, shown = FuseCheerRules.starAt(FuseCheerRules.STAR_AT, 1)
			expect(shown).to.equal(true)
			expect(size).to.equal(FuseCheerRules.STAR_OVER)
			size = FuseCheerRules.starAt(FuseCheerRules.STAR_AT + FuseCheerRules.STAR, 1)
			expect(size).to.equal(1)
			expect(FuseCheerRules.STAR_AT >= FuseCheerRules.POP).to.equal(true)
		end)
		it("never grows the star on its way down", function()
			local last = math.huge
			for step = 0, 50 do
				local size = FuseCheerRules.starAt(
					FuseCheerRules.STAR_AT + step / 50 * FuseCheerRules.STAR,
					1
				)
				expect(size <= last + 1e-9).to.equal(true)
				last = size
			end
		end)
	end)

	describe("FuseCheerRules.total and seenAt", function()
		it("keeps one fuse's moment short", function()
			expect(FuseCheerRules.total(1) <= 1.5).to.equal(true)
		end)
		it("keeps a Fuse all to one moment under two seconds", function()
			expect(FuseCheerRules.total(FuseCheerRules.MOST) <= 2).to.equal(true)
		end)
		it("shows every star landed before the fade starts", function()
			local count = FuseCheerRules.MOST
			local landed = (count - 1) * FuseCheerRules.STAGGER
				+ FuseCheerRules.STAR_AT
				+ FuseCheerRules.STAR
			expect(landed + 0.3 <= FuseCheerRules.fadeAt(count)).to.equal(true)
		end)
		it("is whole until the fade and gone at the end", function()
			expect(FuseCheerRules.seenAt(0, 1)).to.equal(1)
			expect(FuseCheerRules.seenAt(FuseCheerRules.fadeAt(1), 1)).to.equal(1)
			local half = FuseCheerRules.seenAt(FuseCheerRules.fadeAt(1) + FuseCheerRules.OUT / 2, 1)
			expect(math.abs(half - 0.5) < 1e-6).to.equal(true)
			expect(FuseCheerRules.seenAt(FuseCheerRules.total(1), 1)).to.equal(0)
			expect(FuseCheerRules.seenAt(99, 4)).to.equal(0)
		end)
	end)

	describe("FuseCheerRules.ringAt", function()
		it("shows the ring at once and takes it off by MARK", function()
			local seen = FuseCheerRules.ringAt(0)
			expect(seen).to.equal(1)
			seen = FuseCheerRules.ringAt(FuseCheerRules.MARK)
			expect(seen).to.equal(0)
			seen = FuseCheerRules.ringAt(-1)
			expect(seen).to.equal(0)
		end)
		it("swells MARK_BEATS times, under three a second", function()
			local beats, rising, last = 0, false, 0
			for step = 0, 1000 do
				local _, swell = FuseCheerRules.ringAt(step / 1000 * FuseCheerRules.MARK)
				if swell > last + 1e-9 then
					rising = true
				elseif swell < last - 1e-9 and rising then
					rising = false
					beats += 1
				end
				last = swell
			end
			expect(beats).to.equal(FuseCheerRules.MARK_BEATS)
			expect(FuseCheerRules.MARK_BEATS / FuseCheerRules.MARK < 3).to.equal(true)
		end)
		it("stands still with Reduced Motion", function()
			for step = 0, 20 do
				local _, swell = FuseCheerRules.ringAt(step / 20 * FuseCheerRules.MARK, true)
				expect(swell).to.equal(0)
			end
		end)
	end)

	describe("FuseCheerRules.scrollFor", function()
		it("leaves the list where it is when the tile is whole in view", function()
			expect(FuseCheerRules.scrollFor(120, 100, 300, 900, 50)).to.equal(50)
		end)
		it("brings a tile under the view to its middle", function()
			-- a tile from 600 to 700 in a 300 px view: 500 puts 100 px above and below it
			expect(FuseCheerRules.scrollFor(600, 100, 300, 900, 0)).to.equal(500)
		end)
		it("brings a tile over the view back", function()
			expect(FuseCheerRules.scrollFor(0, 100, 300, 900, 400)).to.equal(0)
		end)
		it("never passes the end of the canvas", function()
			expect(FuseCheerRules.scrollFor(820, 80, 300, 900, 0)).to.equal(600)
		end)
		it("stays at the top when the rows all fit", function()
			expect(FuseCheerRules.scrollFor(40, 100, 300, 200, 0)).to.equal(0)
		end)
		it("stands a tile taller than the view with its top at the view's top", function()
			-- a 235 px tile in a 113 px view (a 705 x 338 phone): its picture and name show, not its middle
			expect(FuseCheerRules.scrollFor(940, 235, 113, 1400, 0)).to.equal(940)
			expect(FuseCheerRules.scrollFor(940, 235, 113, 1400, 1000)).to.equal(940)
		end)
	end)

	describe("FuseCheerRules.picSize", function()
		it("keeps the base size where the room allows", function()
			expect(FuseCheerRules.picSize(1, 600, 300, 96, 12, 60, 40)).to.equal(96)
		end)
		it("shrinks for a short room", function()
			expect(FuseCheerRules.picSize(1, 600, 130, 96, 12, 60, 40)).to.equal(70)
		end)
		it("shrinks for four cards in a narrow room and never under the least", function()
			expect(FuseCheerRules.picSize(4, 300, 300, 96, 12, 60, 40)).to.equal(63)
			expect(FuseCheerRules.picSize(4, 100, 300, 96, 12, 60, 40)).to.equal(40)
		end)
	end)
end
