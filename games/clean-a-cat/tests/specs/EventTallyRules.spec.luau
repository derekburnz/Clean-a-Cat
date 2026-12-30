--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("EventTallyRules"))

	describe("EventTallyRules (eventTally, issue 4826)", function()
		it("makes one row of an event's name, three fields and device", function()
			expect(Rules.row("session_end", { "idle", "none", "first_0_10s" }, "phone")).to.equal(
				"session_end|idle|none|first_0_10s|phone"
			)
			expect(Rules.row("shop_tab", { "Codes", "went_to" }, "phone")).to.equal(
				"shop_tab|Codes|went_to||"
			)
			expect(Rules.row("purchase_step", { "CatPass1", "cancelled", "other" }, "phone")).to.equal(
				"purchase_step|CatPass1|cancelled|other|"
			)
			expect(Rules.row("leave_where", nil, "phone")).to.equal("leave_where||||")
			expect(Rules.row("come_back", { "sent", "gift_ready" }, "")).to.equal(
				"come_back|sent|gift_ready||"
			)
		end)

		it("keeps five words whatever a field holds", function()
			expect(Rules.row("shop_tap", { "a|b", "c", "d" }, "phone")).to.equal("shop_tap|ab|c|d|")
		end)

		it("leaves out events nobody waits for, and every step but the join", function()
			expect(Rules.row("wash_done", { "tabby" }, "phone")).to.equal(nil)
			expect(Rules.row("step_time", { "box_opened" }, "phone")).to.equal(nil)
			expect(Rules.row("step_time", { "joined" }, "phone")).to.equal("step_time|joined|||")
		end)

		it("keys an entry by the UTC hour", function()
			expect(Rules.hourKey(0)).to.equal("1970-01-01T00")
			expect(Rules.hourKey(86400 + 3 * 3600 + 3599)).to.equal("1970-01-02T03")
		end)

		it("adds a server's counts to what others wrote", function()
			local entry = Rules.merge({ counts = { a = 2, b = 1 } }, { a = 3, c = 1 })
			expect(entry.counts.a).to.equal(5)
			expect(entry.counts.b).to.equal(1)
			expect(entry.counts.c).to.equal(1)
		end)

		it("starts afresh from anything that is not an entry", function()
			for _, old in
				{ false, "x", {}, { counts = 4 }, { counts = { a = "2", b = -1 } } } :: { any }
			do
				local entry = Rules.merge(old, { a = 1 })
				expect(entry.counts.a).to.equal(1)
				expect(entry.counts.b).to.equal(nil)
			end
			expect(Rules.merge(nil, { a = 1 }).counts.a).to.equal(1)
		end)

		it("stops growing at MAX_ROWS and still counts the rest", function()
			local full: { [string]: number } = {}
			for i = 1, Rules.MAX_ROWS do
				full[`row{i}`] = 1
			end
			local entry = Rules.merge({ counts = full }, { row1 = 1, new1 = 2, new2 = 3 })
			expect(entry.counts.row1).to.equal(2)
			expect(entry.counts.new1).to.equal(nil)
			expect(entry.counts[Rules.MORE]).to.equal(5)
		end)
	end)
end
