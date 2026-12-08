--!strict
return function()
	local TownMapRules = require(game:GetService("ReplicatedStorage").Shared.TownMapRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("TownMapRules (townMap, issue 2047)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownMapRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownMapRules.FLAG]).to.equal(true)
		end)

		it("takes only a station, Home or a spa that exists", function()
			for _, station in TownMapRules.STATIONS do
				expect(TownMapRules.spot(station, 6)).to.equal(station)
			end
			expect(TownMapRules.spot("Home", 6)).to.equal("Home")
			expect(TownMapRules.spot("Spa1", 6)).to.equal("Spa1")
			expect(TownMapRules.spot("Spa6", 6)).to.equal("Spa6")
			expect(TownMapRules.spot("Spa7", 6)).to.equal(nil)
			expect(TownMapRules.spot("Spa0", 6)).to.equal(nil)
			expect(TownMapRules.spot("Spa12", 6)).to.equal(nil)
			expect(TownMapRules.spot("Vault", 6)).to.equal(nil)
			expect(TownMapRules.spot(5, 6)).to.equal(nil)
			expect(TownMapRules.spot(nil, 6)).to.equal(nil)
			expect(TownMapRules.spot(string.rep("a", 40), 6)).to.equal(nil)
		end)

		it("sends Home to the player's own spa and SpaN to spa N", function()
			expect(TownMapRules.slotOf("Home", 3)).to.equal(3)
			expect(TownMapRules.slotOf("Home", nil)).to.equal(nil)
			expect(TownMapRules.slotOf("Spa4", 3)).to.equal(4)
			expect(TownMapRules.slotOf("Stall", 3)).to.equal(nil)
		end)

		it("refuses a trip while carrying, off, off the ring or within 2 s of the last", function()
			expect(TownMapRules.allowed(true, true, false, nil, 10)).to.equal(true)
			expect(TownMapRules.allowed(true, true, true, nil, 10)).to.equal(false)
			expect(TownMapRules.allowed(false, true, false, nil, 10)).to.equal(false)
			expect(TownMapRules.allowed(true, false, false, nil, 10)).to.equal(false)
			expect(TownMapRules.allowed(true, true, false, 9, 10)).to.equal(false)
			expect(TownMapRules.allowed(true, true, false, 8, 10)).to.equal(true)
		end)
	end)
end
