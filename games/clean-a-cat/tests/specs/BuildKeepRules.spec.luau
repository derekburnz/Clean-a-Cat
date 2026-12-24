--!strict
return function()
	local BuildKeepRules = require(game:GetService("ReplicatedStorage").Shared.BuildKeepRules)
	local BuildViewRules = require(game:GetService("ReplicatedStorage").Shared.BuildViewRules)

	local function row(state: string): BuildViewRules.Row
		return {
			kind = "build",
			id = "ThirdTub",
			name = "Third Tub",
			say = "1000 coins",
			state = state,
			icon = "ShopBuildThirdTub",
			price = 1000,
			pieces = { { number = 1, icon = "Hotel", done = false } },
		}
	end
	local function key(of: BuildViewRules.Row): string
		return BuildKeepRules.rowKey(of, "line", { "false" })
	end

	describe("BuildKeepRules", function()
		it("gives two equal rows one key", function()
			expect(key(row("buy"))).to.equal(key(row("buy")))
		end)

		it("tells rows apart by any field, a nested one too", function()
			local base = key(row("buy"))
			local short = row("buy")
			short.short = true
			expect(key(short)).never.to.equal(base)
			local built = row("buy")
			built.pieces = { { number = 1, icon = "Hotel", done = true } }
			expect(key(built)).never.to.equal(base)
			local bits = row("buy")
			bits.bits = { { icon = "Coins", text = "+2%" } }
			expect(key(bits)).never.to.equal(base)
		end)

		it("tells rows apart by the drawn line and the marks", function()
			local one = row("buy")
			local base = BuildKeepRules.rowKey(one, "line", { "false" })
			expect(BuildKeepRules.rowKey(one, "other", { "false" })).never.to.equal(base)
			expect(BuildKeepRules.rowKey(one, "line", { "true" })).never.to.equal(base)
		end)

		it("keeps a running row whose seconds its drawn line does not show", function()
			local before, after = row("running"), row("running")
			before.say, after.say = "Ready in 30s", "Ready in 12s"
			expect(key(before)).to.equal(key(after))
			expect(before.say).to.equal("Ready in 30s")
			local other = row("buy")
			other.say = "2000 coins"
			expect(key(other)).never.to.equal(key(row("buy")))
		end)

		it("tells tab rows apart by a dot and by the marks", function()
			local tabs = { { name = "Build", dot = false, rows = {} } }
			local dotted = { { name = "Build", dot = true, rows = {} } }
			local base = BuildKeepRules.tabsKey(tabs, { "Build" })
			expect(BuildKeepRules.tabsKey(tabs, { "Build" })).to.equal(base)
			expect(BuildKeepRules.tabsKey(dotted, { "Build" })).never.to.equal(base)
			expect(BuildKeepRules.tabsKey(tabs, { "Tub" })).never.to.equal(base)
		end)
	end)
end
