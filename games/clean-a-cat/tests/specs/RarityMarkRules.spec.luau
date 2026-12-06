--!strict
return function()
	local RarityMarkRules = require(game:GetService("ReplicatedStorage").Shared.RarityMarkRules)

	describe("RarityMarkRules", function()
		local CatRules = require(game:GetService("ReplicatedStorage").Shared.CatRules)
		local CounterCardRules =
			require(game:GetService("ReplicatedStorage").Shared.CounterCardRules)
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

		it("is behind its own switch, off by default, and needs the counter's cards", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RarityMarkRules.FLAG]).to.equal(true)
			local function only(...: string)
				local set = { ... }
				return function(flag: string): boolean
					return table.find(set, flag) ~= nil
				end
			end
			expect(RarityMarkRules.on(only("rarityMark"))).to.equal(false)
			expect(RarityMarkRules.on(only("counterCards", "counterLine", "heartBar"))).to.equal(
				false
			)
			expect(
				RarityMarkRules.on(only("rarityMark", "counterCards", "counterLine", "heartBar"))
			).to.equal(true)
		end)

		it("gives every rarity its own shape, so colour is never the only sign", function()
			local seen: { [string]: string } = {}
			local rarities = table.clone(CatRules.RARITIES) :: { string }
			table.insert(rarities, CatRules.SPECIAL)
			for _, rarity in rarities do
				local shape = RarityMarkRules.shape(rarity)
				expect(seen[shape]).to.equal(nil)
				seen[shape] = rarity
			end
			expect(RarityMarkRules.shape("Common")).to.equal("dot")
			expect(RarityMarkRules.shape("Legendary")).to.equal("crown")
			expect(RarityMarkRules.shape("Special")).to.equal("sparkle")
			expect(RarityMarkRules.shape("Mythic")).to.equal("dot")
			expect(RarityMarkRules.shape(nil)).to.equal("dot")
		end)

		it("pulses once for a Rare or better cat only", function()
			expect(RarityMarkRules.pulses("Common")).to.equal(false)
			expect(RarityMarkRules.pulses("Uncommon")).to.equal(false)
			expect(RarityMarkRules.pulses("Rare")).to.equal(true)
			expect(RarityMarkRules.pulses("Epic")).to.equal(true)
			expect(RarityMarkRules.pulses("Legendary")).to.equal(true)
			expect(RarityMarkRules.pulses("Special")).to.equal(true)
			expect(RarityMarkRules.pulses(7)).to.equal(false)
		end)

		it("pulses to 1.15 and back in 0.3 seconds, and not at all with Reduced Motion", function()
			expect(RarityMarkRules.pulse(0)).to.equal(1)
			expect(RarityMarkRules.pulse(RarityMarkRules.PULSE_SECONDS / 2)).to.be.near(
				RarityMarkRules.PULSE_SCALE,
				1e-9
			)
			expect(RarityMarkRules.pulse(RarityMarkRules.PULSE_SECONDS)).to.equal(1)
			expect(RarityMarkRules.pulse(9)).to.equal(1)
			expect(RarityMarkRules.pulse(0 / 0)).to.equal(1)
			expect(RarityMarkRules.pulse(0.15, true)).to.equal(1)
		end)

		it("keeps the face and the gem at the spec's sizes, over their floors", function()
			expect(RarityMarkRules.FACE >= RarityMarkRules.FACE_MIN).to.equal(true)
			expect(RarityMarkRules.GEM >= RarityMarkRules.GEM_MIN).to.equal(true)
			expect(RarityMarkRules.FACE_MIN).to.equal(36)
			expect(RarityMarkRules.GEM_MIN).to.equal(24)
			-- about 50 px wide: narrower than the old 84 px card that collided
			expect(RarityMarkRules.SIZE.X <= 52).to.equal(true)
			expect(RarityMarkRules.SIZE.X < CounterCardRules.SIZE.X).to.equal(true)
		end)

		it("reads a dirt level for the face, and the clean picture for anything else", function()
			expect(RarityMarkRules.dirt(2)).to.equal(2)
			expect(RarityMarkRules.dirt(3.7)).to.equal(3)
			expect(RarityMarkRules.dirt(9)).to.equal(4)
			expect(RarityMarkRules.dirt(0)).to.equal(nil)
			expect(RarityMarkRules.dirt(nil)).to.equal(nil)
			expect(RarityMarkRules.dirt("2")).to.equal(nil)
			expect(RarityMarkRules.dirt(0 / 0)).to.equal(nil)
		end)

		it("rests just over the heart bar, and rides up with every second place's bar", function()
			local height = RarityMarkRules.SIZE.Y
			-- the slim bar: its top is half its height over its middle, in studs and in px
			local studs, lift = RarityMarkRules.offset(1, true)
			expect(studs).to.be.near(
				CounterCardRules.SLIM_UP + CounterCardRules.SLIM_SIZE.Y / 2,
				1e-9
			)
			expect(lift).to.be.near(
				0.5 + (CounterCardRules.SLIM_PX.Y / 2 + RarityMarkRules.GAP) / height,
				1e-9
			)
			local studs2, lift2 = RarityMarkRules.offset(2, true)
			expect(studs2 > studs).to.equal(true)
			expect(lift2 > lift).to.equal(true)
			-- by exactly the bar's own lift
			expect(studs2 - studs).to.be.near(
				CounterCardRules.SLIM_SIZE.Y * CounterCardRules.SLIM_LIFT,
				1e-9
			)
			expect((lift2 - lift) * height).to.be.near(
				CounterCardRules.SLIM_PX.Y * CounterCardRules.SLIM_LIFT,
				1e-9
			)
			-- the full card: on its row, its bottom over the card's top
			local up, over = RarityMarkRules.offset(2, false)
			expect(up).to.equal(CounterCardRules.up(2, false))
			expect(over).to.be.near(
				0.5 + (CounterCardRules.SIZE.Y / 2 + RarityMarkRules.GAP) / height,
				1e-9
			)
			-- its bottom edge never dips into the bar: at least half its own height up
			expect(over > 0.5 and lift > 0.5).to.equal(true)
		end)
	end)
end
