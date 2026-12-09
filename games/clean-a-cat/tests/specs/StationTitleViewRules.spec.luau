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

		it("sizes the pill to its words, never under the minimum", function()
			local codes = 5 * StationTitleViewRules.LETTER_STUDS + StationTitleViewRules.PAD_STUDS
			expect(math.abs(StationTitleViewRules.width("Codes") - codes) < 1e-9).to.equal(true)
			expect(StationTitleViewRules.width("A")).to.equal(StationTitleViewRules.MIN_STUDS)
			expect(
				StationTitleViewRules.width("Advent Calendar")
					> StationTitleViewRules.width("Codes")
			).to.equal(true)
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
