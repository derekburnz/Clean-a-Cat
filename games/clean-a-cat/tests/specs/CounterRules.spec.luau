--!strict
return function()
	local CounterRules = require(game:GetService("ReplicatedStorage").Shared.CounterRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("CounterRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.FLAG]).to.equal(true)
		end)

		it("ships the crate behind its own switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.CRATE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.CRATE_FLAG]).to.equal(true)
		end)

		it("times the crate from when the customer reaches the counter", function()
			local setAt, readyAt = CounterRules.settleTimes(110, 100)
			expect(setAt).to.equal(110)
			expect(readyAt).to.equal(110 + CounterRules.SETTLE_SECONDS)
			-- already there: the cat sits at once, with no crate
			local nowSet, nowReady = CounterRules.settleTimes(nil, 100)
			expect(nowSet).to.equal(100)
			expect(nowReady).to.equal(100)
			local pastSet, pastReady = CounterRules.settleTimes(90, 100)
			expect(pastSet).to.equal(100)
			expect(pastReady).to.equal(100)
		end)

		it("ships the carrier's one cat behind carrierOneCat, off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.ONE_CAT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.ONE_CAT_FLAG]).to.equal(true)
		end)

		it("keeps the cat in the carrier until every device has played the set-down", function()
			local ready = 110 + CounterRules.SETTLE_SECONDS
			-- walking in: the whole walk, the set-down and the grace
			local whole = 10 + CounterRules.SETTLE_SECONDS + CounterRules.SPARE_GRACE
			expect(math.abs(CounterRules.spareWait(110, ready, 100) - whole) < 1e-6).to.equal(true)
			-- the cat sits: only the grace is left, then nothing
			expect(CounterRules.spareWait(110, ready, ready)).to.equal(CounterRules.SPARE_GRACE)
			expect(CounterRules.spareWait(110, ready, ready + CounterRules.SPARE_GRACE)).to.equal(0)
			expect(CounterRules.spareWait(110, ready, ready + 60)).to.equal(0)
			expect(CounterRules.SPARE_GRACE >= 1).to.equal(true)
		end)

		it("lets the cat in the carrier go at once when no set-down plays", function()
			-- drawn at their place: both times are now
			expect(CounterRules.spareWait(100, 100, 100)).to.equal(0)
			expect(CounterRules.spareWait(100, 100, 100, false)).to.equal(0)
			-- a newcomer with both the same still gets a whole set-down on each device
			local setDown = CounterRules.SETTLE_SECONDS + CounterRules.SPARE_GRACE
			expect(math.abs(CounterRules.spareWait(100, 100, 100, true) - setDown) < 1e-6).to.equal(
				true
			)
		end)

		it("tells the carrier's own cat from the packed one", function()
			expect(CounterRules.isCarrierCat("CleanACat_Cat_Smudge_Dirty")).to.equal(true)
			expect(CounterRules.isCarrierCat(CounterRules.PACKED_NAME)).to.equal(false)
			expect(CounterRules.isCarrierCat(CounterRules.CAT_NAME)).to.equal(false)
			expect(CounterRules.isCarrierCat("CleanACat_Prop_Carrier_Door_Swing")).to.equal(false)
		end)

		it("ships helpers waiting for a settled cat behind helperSettle, off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.HELPER_SETTLE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.HELPER_SETTLE_FLAG]).to.equal(true)
		end)

		it("ships the counter cat's own dirt level behind counterDirt, off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.DIRT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.DIRT_FLAG]).to.equal(true)
		end)

		it("lets a cat be taken only once it sits", function()
			expect(CounterRules.settled(112.4, 112)).to.equal(false)
			expect(CounterRules.settled(112.4, 112.4)).to.equal(true)
			expect(CounterRules.settled(nil, 0)).to.equal(true)
			expect(CounterRules.settled("soon", 0)).to.equal(true)
		end)

		it("maps a shown place to the server's line, with or without a cat at the door", function()
			-- the door cat is shown first: place 1 is it, place 2 the line's first
			expect(CounterRules.entryFor(1, true, 3)).to.equal(0)
			expect(CounterRules.entryFor(2, true, 3)).to.equal(1)
			expect(CounterRules.entryFor(4, true, 3)).to.equal(3)
			expect(CounterRules.entryFor(5, true, 3)).to.equal(nil)
			expect(CounterRules.entryFor(1, false, 3)).to.equal(1)
			expect(CounterRules.entryFor(3, false, 3)).to.equal(3)
			expect(CounterRules.entryFor(4, false, 3)).to.equal(nil)
			expect(CounterRules.entryFor(0, false, 3)).to.equal(nil)
		end)

		it("takes a cat from the back and puts the door cat back in front", function()
			local line = { "Tux", "Ginger", "Calico" }
			local orders = { { id = "t" }, { id = "g" }, { id = "c" } }
			local kind, order =
				CounterRules.swapIn(line, orders, 3, { kind = "Siamese", order = { id = "s" } })
			expect(kind).to.equal("Calico")
			expect((order :: any).id).to.equal("c")
			expect(line[1]).to.equal("Siamese")
			expect(line[2]).to.equal("Tux")
			expect(line[3]).to.equal("Ginger")
			expect(#line).to.equal(3)
			expect(orders[1].id).to.equal("s")
			expect(orders[3].id).to.equal("g")
			expect(#orders).to.equal(3)
		end)

		it("takes without a door cat and leaves the rest in order", function()
			local line = { "Tux", "Ginger" }
			local orders = { 1, 2 }
			local kind, order = CounterRules.swapIn(line, orders, 2, nil)
			expect(kind).to.equal("Ginger")
			expect(order).to.equal(2)
			expect(#line).to.equal(1)
			expect(line[1]).to.equal("Tux")
			expect(#orders).to.equal(1)
		end)

		it("refuses a place not in the line, or a line out of step with its orders", function()
			local line = { "Tux" }
			local orders = { 1 }
			expect(CounterRules.swapIn(line, orders, 2, nil)).to.equal(nil)
			expect(CounterRules.swapIn(line, orders, 0, nil)).to.equal(nil)
			expect(CounterRules.swapIn(line, { 1, 2 }, 1, nil)).to.equal(nil)
			expect(#line).to.equal(1)
		end)
	end)
end
