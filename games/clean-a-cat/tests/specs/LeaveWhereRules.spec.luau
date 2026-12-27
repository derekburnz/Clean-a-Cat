--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LeaveRules = require(Shared:WaitForChild("LeaveRules"))
	local Rules = require(Shared:WaitForChild("LeaveWhereRules"))
	local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))
	local TownMapRules = require(Shared:WaitForChild("TownMapRules"))

	local FAR = TownMapRules.FAR + 1
	local function look(gap: number?, hotel: boolean?, other: boolean?): Rules.Look
		return { gap = gap, hotel = hotel == true, other = other == true }
	end
	-- Where a player who left at clock `now` reads after the looks, each { clock, look }.
	local function left(
		looks: { { any } },
		now: number,
		closing: boolean?
	): (string, string, number)
		local stay = Rules.new()
		for _, one in looks do
			Rules.see(stay, one[2], one[1])
		end
		local value, fields = Rules.event(stay, closing == true, now, 150, true)
		expect(fields[3]).to.equal("first_1_3m")
		expect(table.find(Rules.PLACES, fields[1]) ~= nil).to.equal(true)
		expect(table.find(Rules.HOW_FAR, fields[2]) ~= nil).to.equal(true)
		return fields[1], fields[2], value
	end
	local function says(looks: { { any } }, now: number, closing: boolean?): string
		local place, far, value = left(looks, now, closing)
		return `{place} {far} {value}`
	end

	describe("LeaveWhereRules (leaveWhere, issue 4763)", function()
		it("names every place a player can leave from", function()
			expect(says({ { 0, look(0) } }, 5)).to.equal("own_spa home 0")
			expect(says({ { 0, look(TownMapRules.HOME_MARGIN) } }, 5)).to.equal("own_spa home 0")
			expect(says({ { 0, look(0, true) } }, 5)).to.equal("hotel home 0")
			expect(says({ { 0, look(12) } }, 5)).to.equal("by_own_spa home 0")
			expect(says({ { 0, look(FAR) } }, 5)).to.equal("town far_under_1m 5")
			expect(says({ { 0, look(FAR, false, true) } }, 5)).to.equal("other_spa far_under_1m 5")
			expect(says({ { 0, look(nil) } }, 5)).to.equal("no_spa home 0")
			expect(says({}, 5)).to.equal("unknown home 0")
			expect(says({ { 0, look(FAR) } }, 5, true)).to.equal("server_close far_under_1m 5")
		end)

		it("counts the time far away in one go, as the button showed", function()
			-- from the first far look, a minute and up is over_1m
			local out = { { 10, look(0) }, { 20, look(FAR) }, { 40, look(90) } }
			expect(says(out, 79)).to.equal("town far_under_1m 59")
			expect(says(out, 80)).to.equal("town far_over_1m 60")
			-- between NEAR and FAR it stays far on the way in, and is not far on the way out
			local middle = (TownMapRules.NEAR + TownMapRules.FAR) / 2
			expect(says({ { 0, look(FAR) }, { 30, look(middle) } }, 70)).to.equal(
				"town far_over_1m 70"
			)
			expect(says({ { 0, look(0) }, { 30, look(middle) } }, 70)).to.equal("by_own_spa home 0")
			-- a stop at home starts the count again
			expect(says({ { 0, look(FAR) }, { 50, look(0) }, { 60, look(FAR) } }, 70)).to.equal(
				"town far_under_1m 10"
			)
		end)

		it("sends names Roblox takes, well under its 8000 field combinations", function()
			expect(TelemetryRules.validName(Rules.EVENT)).to.equal(true)
			for _, list in { Rules.PLACES, Rules.HOW_FAR } do
				for _, name in list do
					expect(TelemetryRules.validName(name)).to.equal(true)
				end
			end
			expect(#Rules.PLACES * #Rules.HOW_FAR * #LeaveRules.BANDS * 2 < 1000).to.equal(true)
		end)
	end)
end
