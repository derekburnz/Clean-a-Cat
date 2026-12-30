--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local EventTallyRules = require(Shared:WaitForChild("EventTallyRules"))
	local Rules = require(Shared:WaitForChild("ReturnWhoRules"))
	local TelemetryRules = require(Shared:WaitForChild("TelemetryRules"))

	local HOUR, DAY = 3600, 86400
	local MADE = 20000 * DAY + 20 * HOUR -- joined at 8 PM UTC
	local MIDNIGHT = 20001 * DAY
	local SHORT, LONG = Rules.words(60, false, false), Rules.words(900, true, true)

	local function said(events: { { string } }): string
		local out = {}
		for _, fields in events do
			table.insert(out, table.concat(fields, " "))
		end
		return table.concat(out, ", ")
	end

	describe("ReturnWhoRules (returnWho, issue 5300)", function()
		it("says the first day in short words", function()
			expect(Rules.words(179, false, false)).to.equal("under_3m-no_gift-no_helper")
			expect(Rules.words(180, true, false)).to.equal("3_10m-gift-no_helper")
			expect(Rules.words(599, false, true)).to.equal("3_10m-no_gift-helper")
			expect(Rules.words(600, true, true)).to.equal("over_10m-gift-helper")
		end)

		it(
			"counts the first day at the leave and the return the next day, with the same words",
			function()
				local funnel = {}
				expect(said(Rules.leave(funnel, MADE, MADE, MADE + 60, SHORT))).to.equal(
					`first_day {SHORT} same_day`
				)
				local back = Rules.arrive(funnel, MADE, MIDNIGHT + HOUR, MIDNIGHT + HOUR + 1)
				expect(table.concat(back :: { string }, " ")).to.equal(`next_day {SHORT} same_day`)
				expect(next(funnel)).to.equal(nil)
			end
		)

		it("counts a first session past midnight as no return", function()
			local funnel = {}
			expect(Rules.arrive(funnel, MADE, MADE, MIDNIGHT + 60)).to.equal(nil)
			expect(said(Rules.leave(funnel, MADE, MADE, MIDNIGHT + 60, LONG))).to.equal(
				`first_day {LONG} after_midnight`
			)
			-- and a visit later that day is one
			local back = Rules.arrive(funnel, MADE, MIDNIGHT + HOUR, MIDNIGHT + HOUR)
			expect((back :: { string })[1]).to.equal("next_day")
		end)

		it("counts a second visit on the same day as no return, and the save once", function()
			local funnel = {}
			Rules.leave(funnel, MADE, MADE, MADE + 60, SHORT)
			expect(Rules.arrive(funnel, MADE, MADE + HOUR, MADE + HOUR)).to.equal(nil)
			expect(#Rules.leave(funnel, MADE, MADE + HOUR, MADE + HOUR + 9, SHORT)).to.equal(0)
			expect(said(Rules.leave(funnel, MADE, MADE + HOUR, MADE + 2 * HOUR, LONG))).to.equal(
				`taken_back {SHORT} same_day, first_day {LONG} same_day`
			)
			expect(Rules.waiting(funnel)).to.equal(LONG)
		end)

		it("counts the return once", function()
			local funnel = {}
			Rules.leave(funnel, MADE, MADE, MADE + 60, SHORT)
			local at = MIDNIGHT + HOUR
			expect(Rules.arrive(funnel, MADE, at, at)).to.be.ok()
			expect(#Rules.leave(funnel, MADE, at, at + 60, LONG)).to.equal(0)
			expect(Rules.arrive(funnel, MADE, at + HOUR, at + HOUR)).to.equal(nil)
		end)

		it("puts a return looked at after midnight on its own day", function()
			local funnel = {}
			Rules.leave(funnel, MADE, MADE, MADE + 60, SHORT)
			local late = MIDNIGHT + DAY
			local back = Rules.arrive(funnel, MADE, late - 1, late + 1)
			expect(table.concat(back :: { string }, " ")).to.equal(
				`next_day {SHORT} after_midnight`
			)
		end)

		it("forgets a save that comes back later than the next day", function()
			local funnel = {}
			Rules.leave(funnel, MADE, MADE, MADE + 60, SHORT)
			local at = MIDNIGHT + DAY + HOUR
			expect(Rules.arrive(funnel, MADE, at, at)).to.equal(nil)
			expect(next(funnel)).to.equal(nil)
		end)

		it("leaves out older saves, saves with no first day and other marks", function()
			local funnel = { ["return_v2:1"] = true }
			local at = MADE + 9 * DAY
			expect(Rules.arrive(funnel, MADE, at, at)).to.equal(nil)
			expect(#Rules.leave(funnel, MADE, at, at + 60, LONG)).to.equal(0)
			expect(#Rules.leave(funnel, 0, at, at + 60, LONG)).to.equal(0)
			expect(#Rules.leave(funnel, MADE, MADE, MIDNIGHT + DAY, LONG)).to.equal(0)
			expect(funnel["return_v2:1"]).to.equal(true)
		end)

		it("sends words Roblox takes, and our own store counts them", function()
			expect(TelemetryRules.validName(Rules.EVENT)).to.equal(true)
			expect(EventTallyRules.row(Rules.EVENT, { "first_day", LONG, "same_day" }, "phone")).to.equal(
				`return_who|first_day|{LONG}|same_day|`
			)
		end)
	end)
end
