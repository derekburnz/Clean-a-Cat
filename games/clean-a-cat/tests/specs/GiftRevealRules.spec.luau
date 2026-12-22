--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local GiftRevealRules = require(Shared.GiftRevealRules)
	local LiveFlags = require(Shared.LiveFlags)
	local TownGiftRules = require(Shared.TownGiftRules)

	describe("GiftRevealRules (giftReveal, issue 3303)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, GiftRevealRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[GiftRevealRules.FLAG]).to.equal(true)
		end)

		it("lights one to five stars, more for a rarer reward, for every town gift", function()
			expect(GiftRevealRules.stars("Common")).to.equal(1)
			expect(GiftRevealRules.stars("Legendary")).to.equal(GiftRevealRules.STAR_SLOTS)
			expect(GiftRevealRules.stars("Nope")).to.equal(1)
			for _, entry in TownGiftRules.REWARDS do
				expect(GiftRevealRules.stars(entry.rarity)).to.equal(
					TownGiftRules.rank(entry.rarity)
				)
			end
		end)

		it("pops the prize from its strip size past 1 and settles at 1", function()
			expect(GiftRevealRules.prizeScale(0)).to.equal(GiftRevealRules.POP_FROM)
			expect(
				math.abs(
					GiftRevealRules.prizeScale(GiftRevealRules.POP_PEAK_AT)
						- GiftRevealRules.POP_PEAK
				) < 1e-6
			).to.equal(true)
			expect(GiftRevealRules.prizeScale(GiftRevealRules.POP_SECONDS)).to.equal(1)
			expect(GiftRevealRules.prizeScale(99)).to.equal(1)
			local top = 0
			for step = 0, 100 do
				top = math.max(top, GiftRevealRules.prizeScale(step / 100))
			end
			expect(top <= GiftRevealRules.POP_PEAK + 1e-6).to.equal(true)
		end)

		it("lifts once, breathes gently and opens one ring that fades out", function()
			expect(GiftRevealRules.lift(0)).to.equal(0)
			expect(GiftRevealRules.lift(GiftRevealRules.LIFT)).to.equal(1)
			expect(GiftRevealRules.lift(9)).to.equal(1)
			for step = 0, 50 do
				local size = GiftRevealRules.breath(step / 10)
				expect(math.abs(size - 1) <= GiftRevealRules.BREATH + 1e-6).to.equal(true)
			end
			local size, fade = GiftRevealRules.ring(0)
			expect(size).to.equal(0)
			expect(fade).to.equal(0)
			size, fade = GiftRevealRules.ring(GiftRevealRules.RING_SECONDS)
			expect(size).to.equal(1)
			expect(fade).to.equal(1)
		end)

		it("brings the pieces in one order: stars, name, rarity pill, tick", function()
			for _, rarity in { "Common", "Uncommon", "Rare", "Epic", "Legendary" } do
				local last = GiftRevealRules.starAt(GiftRevealRules.stars(rarity))
				expect(GiftRevealRules.nameAt(rarity) > last).to.equal(true)
				expect(GiftRevealRules.chipAt(rarity) > GiftRevealRules.nameAt(rarity)).to.equal(
					true
				)
				expect(GiftRevealRules.okAt(rarity) > GiftRevealRules.chipAt(rarity)).to.equal(true)
				-- short enough that nobody waits: the tick is in within a second and a half
				expect(GiftRevealRules.okAt(rarity) + GiftRevealRules.PIECE_POP <= 1.5).to.equal(
					true
				)
			end
			local gap = GiftRevealRules.starAt(2) - GiftRevealRules.starAt(1)
			expect(math.abs(gap - GiftRevealRules.STAR_EVERY) < 1e-9).to.equal(true)
		end)

		it("lets no tap close the pop-up before the tick button is in", function()
			expect(GiftRevealRules.mayClose("Common", 0)).to.equal(false)
			expect(GiftRevealRules.mayClose("Legendary", GiftRevealRules.okAt("Legendary"))).to.equal(
				false
			)
			expect(
				GiftRevealRules.mayClose(
					"Legendary",
					GiftRevealRules.okAt("Legendary") + GiftRevealRules.PIECE_POP
				)
			).to.equal(true)
		end)

		it(
			"giftTick (issue 3896): the tick is in within 3 s of the pickup, after the prize",
			function()
				expect(table.find(LiveFlags.KEYS, GiftRevealRules.TICK_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[GiftRevealRules.TICK_FLAG]).to.equal(true)
				local tickIn = GiftRevealRules.TICK_ROLL
					+ GiftRevealRules.TICK_HOLD
					+ GiftRevealRules.TICK_AT
					+ GiftRevealRules.PIECE_POP
				expect(tickIn <= 3).to.equal(true)
				expect(GiftRevealRules.TICK_AT > 0).to.equal(true)
				for _, rarity in { "Common", "Legendary" } do
					expect(GiftRevealRules.TICK_AT < GiftRevealRules.okAt(rarity)).to.equal(true)
				end
			end
		)

		it(
			"giftTick: the tick works from its first frame, the dim only once it has popped in",
			function()
				local at = GiftRevealRules.TICK_AT
				expect(GiftRevealRules.tickMayClose(at - 0.01, true)).to.equal(false)
				expect(GiftRevealRules.tickMayClose(at, true)).to.equal(true)
				expect(GiftRevealRules.tickMayClose(at, false)).to.equal(false)
				expect(GiftRevealRules.tickMayClose(at + GiftRevealRules.PIECE_POP, false)).to.equal(
					true
				)
			end
		)

		it(
			"giftTick: a skip shows every piece and lets the tick close at once, not the dim",
			function()
				expect(GiftRevealRules.tickMayClose(0, true, true)).to.equal(true)
				expect(GiftRevealRules.tickMayClose(0, false, true)).to.equal(false)
				for _, rarity in { "Common", "Legendary" } do
					local settled = GiftRevealRules.settledAt(rarity)
					expect(GiftRevealRules.piece(settled - GiftRevealRules.okAt(rarity))).to.equal(
						1
					)
					expect(settled >= GiftRevealRules.POP_SECONDS).to.equal(true)
				end
			end
		)

		it("giftTick: a shorter roll keeps the card speed", function()
			local from = GiftRevealRules.rollFrom(62, 4550, 2.1, 4.2)
			expect(math.abs((4550 - from) / 2.1 - (4550 - 62) / 4.2) < 1e-6).to.equal(true)
			expect(GiftRevealRules.rollFrom(62, 4550, 4.2, 4.2)).to.equal(62)
		end)

		it("pops a piece from half size to 1 and never blinks", function()
			expect(GiftRevealRules.piece(0)).to.equal(0.5)
			expect(GiftRevealRules.piece(GiftRevealRules.PIECE_POP)).to.equal(1)
			expect(GiftRevealRules.piece(9)).to.equal(1)
			-- twinkles stay under one a second, far under the three flashes a second limit
			expect(GiftRevealRules.TWINKLE_SECONDS >= 1).to.equal(true)
		end)
	end)
end
