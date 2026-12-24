--!strict
-- StationTitleViewRules (stationLayout, issue 2567): every town station has a short name, its pill fits the words,
-- and the red "!" hangs over the name instead of on it.
return function()
	local StationTitleViewRules =
		require(game:GetService("ReplicatedStorage").Shared.StationTitleViewRules)
	local ReadyBangViewRules =
		require(game:GetService("ReplicatedStorage").Shared.ReadyBangViewRules)

	describe("StationTitleViewRules", function()
		it("names the stations in a word or two", function()
			expect(StationTitleViewRules.text("Feedback")).to.equal("Feedback")
			expect(StationTitleViewRules.text("Codes")).to.equal("Codes")
			expect(StationTitleViewRules.text("Gift")).to.equal("Free Pet")
			expect(StationTitleViewRules.text("Nowhere")).to.equal(nil)
		end)

		it("gives a stand its window's name with signClear (issue 3894)", function()
			local text = StationTitleViewRules.text
			expect(text("Board", true)).to.equal("What's new")
			expect(text("Feedback", true)).to.equal("Send feedback")
			expect(text("EventBooth", true, true)).to.equal("Winter Bells")
			expect(text("EventBooth", true, false)).to.equal("Event Booth")
			expect(text("Stall", true)).to.equal("Market")
			expect(text("Stall")).to.equal("Market")
			expect(text("Nowhere", true)).to.equal(nil)
		end)

		it("hides a name over a HUD piece or the top bar until it is well clear", function()
			local hides = StationTitleViewRules.hides
			local blocks = { { l = 100, t = 50, r = 200, b = 100 } }
			local function at(l: number, t: number)
				return { l = l, t = t, r = l + 60, b = t + 20 }
			end
			expect(hides(at(120, 60), blocks, false)).to.equal(true)
			expect(hides(at(300, 60), blocks, false)).to.equal(false)
			expect(hides(at(300, -5), blocks, false)).to.equal(true) -- the top bar
			-- 8 px clear: a name on show stays, a hidden one waits
			expect(hides(at(208, 60), blocks, false)).to.equal(false)
			expect(hides(at(208, 60), blocks, true)).to.equal(true)
			expect(hides(at(220, 60), blocks, true)).to.equal(false)
		end)

		it("measures the pill on the screen, smaller further away", function()
			local near = StationTitleViewRules.box(400, 200, 20, "Market", 338, 70)
			local far = StationTitleViewRules.box(400, 200, 80, "Market", 338, 70)
			expect(math.abs((near.l + near.r) / 2 - 400) < 1e-6).to.equal(true)
			expect(math.abs((near.b - near.t) - 4 * (far.b - far.t)) < 1e-6).to.equal(true)
		end)

		it("sizes the pill to its words, never under the minimum", function()
			local codes = 5 * StationTitleViewRules.LETTER_STUDS + StationTitleViewRules.PAD_STUDS
			expect(math.abs(StationTitleViewRules.width("Codes") - codes) < 1e-9).to.equal(true)
			expect(StationTitleViewRules.width("A")).to.equal(StationTitleViewRules.MIN_STUDS)
			expect(
				StationTitleViewRules.width("Advent Calendar")
					> StationTitleViewRules.width("Codes")
			).to.equal(true)
		end)

		it("measures a loud name bigger, and keeps it under the soft ! (issue 4054)", function()
			local words = "FREE PET!"
			expect(StationTitleViewRules.tall(false)).to.equal(StationTitleViewRules.TALL)
			expect(StationTitleViewRules.over(false)).to.equal(StationTitleViewRules.OVER)
			expect(StationTitleViewRules.tall(true)).to.equal(StationTitleViewRules.LOUD_TALL)
			expect(StationTitleViewRules.over(true)).to.equal(StationTitleViewRules.LOUD_OVER)
			expect(StationTitleViewRules.width(words, true)).to.equal(
				#words * StationTitleViewRules.LOUD_LETTER_STUDS
			)
			expect(StationTitleViewRules.width("A", true)).to.equal(StationTitleViewRules.MIN_STUDS)
			local plain = StationTitleViewRules.box(400, 200, 20, words, 338, 70)
			local loud = StationTitleViewRules.box(400, 200, 20, words, 338, 70, true)
			expect(loud.b - loud.t > plain.b - plain.t).to.equal(true)
			expect(loud.r - loud.l > plain.r - plain.l).to.equal(true)
			-- its capitals stay under the soft "!" hung over a named stand, at the low end of its bob too
			local soft = ReadyBangViewRules.look(true, false, true, true)
			local capsTop = StationTitleViewRules.LOUD_OVER
				+ StationTitleViewRules.LOUD_TALL * StationTitleViewRules.LOUD_CAPS_TOP
			expect(capsTop <= soft.over - soft.studs / 2 - soft.bob).to.equal(true)
		end)

		it("stops stepping away from the HUD with titleStay (issue 4171)", function()
			-- Derek 2026-12-23: "whenevr ui goes infront of the station titles they disappear". A name over the
			-- coins hides under signClear alone; with titleStay it stays and the HUD only covers it.
			local coins = { l = 706, t = 6, r = 821, b = 43 }
			local name = StationTitleViewRules.box(760, 30, 40, "Codes", 390, 70)
			expect(StationTitleViewRules.hides(name, { coins }, false)).to.equal(true)
			expect(StationTitleViewRules.STAY_FLAG).to.equal("titleStay")
			expect(StationTitleViewRules.stepsAway(true, false)).to.equal(true)
			expect(StationTitleViewRules.stepsAway(true, true)).to.equal(false)
			expect(StationTitleViewRules.stepsAway(false, false)).to.equal(false)
			expect(StationTitleViewRules.stepsAway(false, true)).to.equal(false)
		end)

		it("hangs the red ! above the name", function()
			local titled = ReadyBangViewRules.look(true, false, true)
			expect(titled.over).to.equal(ReadyBangViewRules.TITLED_OVER)
			expect(
				ReadyBangViewRules.TITLED_OVER
					>= StationTitleViewRules.OVER
						+ StationTitleViewRules.TALL
						+ ReadyBangViewRules.STUDS / 2
			).to.equal(true)
			expect(ReadyBangViewRules.look(true, false).over).to.equal(ReadyBangViewRules.OVER)
		end)
	end)
end
