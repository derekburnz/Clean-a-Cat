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

		it(
			"shows the whole tag with room, the gem alone when cats are close on screen, nothing when closer",
			function()
				local full, gem = RarityMarkRules.ROOM_FULL, RarityMarkRules.ROOM_GEM
				-- whole tags never touch: the room is the tag's width and a gap; gems alone the same
				expect(full >= RarityMarkRules.SIZE.X + RarityMarkRules.GAP).to.equal(true)
				expect(gem >= RarityMarkRules.GEM + 2 * RarityMarkRules.GEM_EDGE).to.equal(true)
				expect(gem < full).to.equal(true)
				expect(RarityMarkRules.mode(nil)).to.equal("full") -- one cat alone
				expect(RarityMarkRules.mode(nil, "none")).to.equal("full")
				expect(RarityMarkRules.mode(full, "full")).to.equal("full")
				expect(RarityMarkRules.mode(full - 1, "full")).to.equal("gem")
				expect(RarityMarkRules.mode(gem, "gem")).to.equal("gem")
				expect(RarityMarkRules.mode(gem - 1, "gem")).to.equal("none")
				expect(RarityMarkRules.mode(0, "full")).to.equal("none")
				-- growing back needs a little more room, so a tag at the edge does not flicker
				local slack = RarityMarkRules.ROOM_SLACK
				expect(RarityMarkRules.mode(full, "gem")).to.equal("gem")
				expect(RarityMarkRules.mode(full + slack, "gem")).to.equal("full")
				expect(RarityMarkRules.mode(gem, "none")).to.equal("none")
				expect(RarityMarkRules.mode(gem + slack, "none")).to.equal("gem")
				expect(RarityMarkRules.mode(full + slack, "none")).to.equal("full")
				expect(RarityMarkRules.mode(full + slack)).to.equal("full")
				expect(RarityMarkRules.mode(0 / 0, "gem")).to.equal("gem") -- a bad number changes nothing
				expect(RarityMarkRules.mode(0 / 0)).to.equal("full")
			end
		)

		it(
			"is the face in its ring alone with rarityRing, smaller where cats are close (issue 1923)",
			function()
				local LiveFlagsNow = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(LiveFlagsNow.OFF_BY_DEFAULT[RarityMarkRules.RING_FLAG]).to.equal(true)
				local side = RarityMarkRules.FACE + 2 * RarityMarkRules.RING
				expect(RarityMarkRules.size(true)).to.equal(Vector2.new(side, side))
				expect(RarityMarkRules.size(false)).to.equal(RarityMarkRules.SIZE)
				expect(RarityMarkRules.size(nil)).to.equal(RarityMarkRules.SIZE)
				expect(RarityMarkRules.SMALL_FACE >= 24).to.equal(true)
				-- what shows, by mode
				expect(RarityMarkRules.tall("full", true)).to.equal(side)
				expect(RarityMarkRules.tall("gem", true)).to.equal(
					RarityMarkRules.SMALL_FACE + 2 * RarityMarkRules.RING
				)
				expect(RarityMarkRules.tall("none", true)).to.equal(0)
				expect(RarityMarkRules.tall("full", false)).to.equal(RarityMarkRules.SIZE.Y)
				expect(RarityMarkRules.tall(nil, false)).to.equal(0)
				-- the rooms are the ring tag's: whole faces never touch, small ones neither
				expect(RarityMarkRules.mode(side + RarityMarkRules.GAP, "full", true)).to.equal(
					"full"
				)
				expect(RarityMarkRules.mode(side, "full", true)).to.equal("gem")
				expect(RarityMarkRules.mode(RarityMarkRules.RING_ROOM_SMALL, "gem", true)).to.equal(
					"gem"
				)
				expect(RarityMarkRules.mode(RarityMarkRules.RING_ROOM_SMALL - 1, "gem", true)).to.equal(
					"none"
				)
				-- its bottom still rests GAP px over the slim bar's top
				local studs, lift = RarityMarkRules.offset(1, true, true)
				local oldStuds, oldLift = RarityMarkRules.offset(1, true, false)
				expect(studs).to.equal(oldStuds)
				expect((lift - 0.5) * side).to.be.near(
					(oldLift - 0.5) * RarityMarkRules.SIZE.Y,
					1e-9
				)
			end
		)

		it("tells the Take pill where the top of the bar and the tag is (issue 1922)", function()
			local gap = RarityMarkRules.GAP
			for _, slim in { true, false } do
				for place = 1, 6 do
					-- no tag: just over the heart bar, where the tag's own bottom would rest
					local bare = RarityMarkRules.over(place, slim, nil, false)
					local studs, lift = RarityMarkRules.offset(place, slim, false)
					expect(bare.X).to.equal(studs)
					expect(bare.Y).to.be.near((lift - 0.5) * RarityMarkRules.SIZE.Y, 1e-9)
					-- with a tag: over all of it that shows, with a gap, in every mode and both looks
					for _, ring in { true, false } do
						for _, mode in { "full", "gem", "none" } do
							local over = RarityMarkRules.over(place, slim, mode :: any, ring)
							local tall = RarityMarkRules.tall(mode :: any, ring)
							expect(over.X).to.equal(studs)
							expect(over.Y).to.be.near(
								bare.Y + (if tall > 0 then tall + gap else 0),
								1e-9
							)
							expect(over.Y >= bare.Y).to.equal(true)
						end
					end
				end
			end
		end)

		it("measures the room as the least distance between two counter cats on screen", function()
			expect(RarityMarkRules.room({})).to.equal(nil)
			expect(RarityMarkRules.room({ Vector2.new(10, 10) })).to.equal(nil)
			local points = {
				Vector2.new(0, 0),
				Vector2.new(100, 0),
				Vector2.new(130, 40),
				Vector2.new(400, 0),
			}
			expect(RarityMarkRules.room(points)).to.be.near(50, 1e-9)
			-- the iPhone 14 capture: six cats about 30 px apart is too close for whole tags and for gems
			local six = {}
			for i = 1, 6 do
				table.insert(six, Vector2.new(300 + 30 * i, 200))
			end
			expect(RarityMarkRules.mode(RarityMarkRules.room(six), "full")).to.equal("none")
		end)

		describe("shown all over the spa and sized by distance (tagAlways, issue 3286)", function()
			it("is its own switch", function()
				expect(RarityMarkRules.always(function(flag: string)
					return flag == RarityMarkRules.ALWAYS_FLAG
				end)).to.equal(true)
				expect(RarityMarkRules.always(function()
					return false
				end)).to.equal(false)
				expect(RarityMarkRules.SPA_FAR > 32).to.equal(true)
			end)

			it(
				"is a bit smaller up close and smaller still further off, never under the floor",
				function()
					local near = RarityMarkRules.NEAR_SCALE
					expect(near < 1).to.equal(true)
					expect(RarityMarkRules.scaleAt(0)).to.equal(near)
					expect(RarityMarkRules.scaleAt(RarityMarkRules.NEAR_STUDS)).to.equal(near)
					expect(RarityMarkRules.scaleAt(nil)).to.equal(near)
					expect(RarityMarkRules.scaleAt(0 / 0)).to.equal(near)
					local last = near
					for distance = 1, 200 do
						local scale = RarityMarkRules.scaleAt(distance)
						expect(scale <= last).to.equal(true)
						expect(scale >= RarityMarkRules.MIN_SCALE - 1e-9).to.equal(true)
						last = scale
					end
					expect(RarityMarkRules.scaleAt(2 * RarityMarkRules.NEAR_STUDS)).to.be.near(
						near / 2,
						0.03
					)
					expect(RarityMarkRules.scaleAt(RarityMarkRules.SPA_FAR)).to.be.near(
						RarityMarkRules.MIN_SCALE,
						1e-9
					)
				end
			)

			it("is twice as big at every distance with tagBig, and only with tagAlways", function()
				expect(RarityMarkRules.BIG_BY >= 2).to.equal(true)
				for distance = 0, 200, 5 do
					expect(RarityMarkRules.scaleAt(distance, true)).to.be.near(
						RarityMarkRules.BIG_BY * RarityMarkRules.scaleAt(distance),
						1e-9
					)
					expect(RarityMarkRules.scaleAt(distance, false)).to.equal(
						RarityMarkRules.scaleAt(distance)
					)
				end
				expect(RarityMarkRules.scaleAt(nil, true)).to.be.near(
					RarityMarkRules.BIG_BY * RarityMarkRules.NEAR_SCALE,
					1e-9
				)
				expect(RarityMarkRules.big(function(flag: string)
					return flag == RarityMarkRules.BIG_FLAG or flag == RarityMarkRules.ALWAYS_FLAG
				end)).to.equal(true)
				expect(RarityMarkRules.big(function(flag: string)
					return flag == RarityMarkRules.BIG_FLAG
				end)).to.equal(false)
				-- the Take pill still rests over the bigger tag
				local small =
					RarityMarkRules.over(nil, false, "full", true, RarityMarkRules.NEAR_SCALE)
				local large =
					RarityMarkRules.over(nil, false, "full", true, 2 * RarityMarkRules.NEAR_SCALE)
				expect(large.Y > small.Y).to.equal(true)
			end)

			it(
				"is one steady size with tagOneSize, apart at the counter on small phones (issue 4586)",
				function()
					expect(LiveFlags.OFF_BY_DEFAULT[RarityMarkRules.ONE_FLAG]).to.equal(true)
					local function only(...: string)
						local set = { ... }
						return function(flag: string): boolean
							return table.find(set, flag) ~= nil
						end
					end
					expect(RarityMarkRules.oneSize(only("tagOneSize"))).to.equal(false)
					expect(RarityMarkRules.oneSize(only("tagOneSize", "tagAlways"))).to.equal(false)
					expect(RarityMarkRules.oneSize(only("tagOneSize", "tagAlways", "rarityRing"))).to.equal(
						true
					)
					expect(RarityMarkRules.oneSize(only("tagAlways", "rarityRing"))).to.equal(false)
					-- every phone gets the same size, a taller screen a bigger one, up to tagBig's size up close
					for _, height in { 320, 338, 375, 390 } do
						expect(RarityMarkRules.oneScale(height)).to.equal(RarityMarkRules.ONE_LEAST)
					end
					expect(RarityMarkRules.oneScale(nil)).to.equal(RarityMarkRules.ONE_LEAST)
					expect(RarityMarkRules.oneScale(0 / 0)).to.equal(RarityMarkRules.ONE_LEAST)
					expect(RarityMarkRules.oneScale(1080)).to.equal(RarityMarkRules.ONE_MOST)
					expect(RarityMarkRules.oneScale(1080)).to.be.near(
						RarityMarkRules.scaleAt(0, true),
						1e-6
					)
					expect(
						RarityMarkRules.ONE_LEAST * RarityMarkRules.FACE >= RarityMarkRules.FACE_MIN
					).to.equal(true)
					-- counter places 4.2 studs apart, the camera 22 studs off (Derek's picture), 70 degrees tall: the
					-- tags and the bars under them stay clear of their neighbours on every screen
					for _, height in { 338, 375, 390, 820, 1080 } do
						local scale = RarityMarkRules.oneScale(height)
						local apart = 4.2 * height / (2 * math.tan(math.rad(35)) * 22)
						expect(RarityMarkRules.size(true).X * scale < apart).to.equal(true)
						expect(CounterCardRules.oneBar(scale).X < apart).to.equal(true)
					end
					-- the tag rests GAP px over the px bar, and the Take pill over both
					local bar = CounterCardRules.oneBar(RarityMarkRules.ONE_LEAST)
					local tall = RarityMarkRules.size(true).Y * RarityMarkRules.ONE_LEAST
					local up, lift =
						RarityMarkRules.offset(nil, true, true, RarityMarkRules.ONE_LEAST, bar.Y)
					expect(up).to.equal(CounterCardRules.SLIM_UP)
					expect((lift - 0.5) * tall).to.be.near(bar.Y / 2 + RarityMarkRules.GAP, 1e-4)
					local top = RarityMarkRules.over(
						nil,
						true,
						"full",
						true,
						RarityMarkRules.ONE_LEAST,
						bar.Y
					)
					expect(top.X).to.be.near(CounterCardRules.SLIM_UP, 1e-4)
					expect(top.Y).to.be.near(bar.Y / 2 + tall + 2 * RarityMarkRules.GAP, 1e-3)
				end
			)

			it("shows only from inside the spa with tagInside, and only with tagAlways", function()
				expect(LiveFlags.OFF_BY_DEFAULT[RarityMarkRules.INSIDE_FLAG]).to.equal(true)
				expect(RarityMarkRules.insideOnly(function(flag: string)
					return flag == RarityMarkRules.INSIDE_FLAG
						or flag == RarityMarkRules.ALWAYS_FLAG
				end)).to.equal(true)
				expect(RarityMarkRules.insideOnly(function(flag: string)
					return flag == RarityMarkRules.INSIDE_FLAG
				end)).to.equal(false)
				-- under the roof, or a moment under a gap in it: still shown; out of the door: gone
				expect(RarityMarkRules.hiddenOutside(0)).to.equal(false)
				expect(RarityMarkRules.hiddenOutside(RarityMarkRules.OUT_SECONDS / 2)).to.equal(
					false
				)
				expect(RarityMarkRules.hiddenOutside(RarityMarkRules.OUT_SECONDS)).to.equal(true)
				expect(RarityMarkRules.hiddenOutside(60)).to.equal(true)
				-- back in, a hidden tag comes straight back
				expect(RarityMarkRules.mode(nil, "none", true, true, 1)).to.equal("full")
				expect(RarityMarkRules.mode(0, "none", true, true, 1)).to.equal("gem")
			end)

			it("never drops to nothing, and judges the room for the smaller tag", function()
				expect(RarityMarkRules.mode(0, "full", true, true, 0.5)).to.equal("gem")
				expect(RarityMarkRules.mode(0, "none", false, true, 1)).to.equal("gem")
				local full = RarityMarkRules.RING_ROOM_FULL
				expect(RarityMarkRules.mode(full * 0.5, "full", true, true, 0.5)).to.equal("full")
				expect(RarityMarkRules.mode(full * 0.5, "full", true, false, 0.5)).to.equal("none")
				expect(RarityMarkRules.mode(full * 0.5 - 1, "full", true, true, 0.5)).to.equal(
					"gem"
				)
				expect(RarityMarkRules.mode(nil, "gem", true, true, 0.5)).to.equal("full")
			end)

			it("rests a smaller tag in the same place over the heart bar", function()
				for _, slim in { true, false } do
					for _, ring in { true, false } do
						local studs, lift = RarityMarkRules.offset(2, slim, ring)
						local studsHalf, liftHalf = RarityMarkRules.offset(2, slim, ring, 0.5)
						local height = RarityMarkRules.size(ring).Y
						expect(studsHalf).to.equal(studs)
						-- the bottom edge is (lift - 0.5) heights over the anchor: the same px at either size
						expect((liftHalf - 0.5) * height * 0.5).to.be.near(
							(lift - 0.5) * height,
							1e-6
						)
						local over = RarityMarkRules.over(2, slim, "full", ring)
						local overHalf = RarityMarkRules.over(2, slim, "full", ring, 0.5)
						expect(over.Y - overHalf.Y).to.be.near(height * 0.5, 1e-6)
					end
				end
			end)
		end)
	end)
end
