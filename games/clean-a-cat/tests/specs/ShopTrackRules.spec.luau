--!strict
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local ShopTrackRules = require(Shared.ShopTrackRules)
	local StarterViewRules = require(Shared.StarterViewRules)
	local StoreTabRules = require(Shared.StoreTabRules)
	local TelemetryRules = require(Shared.TelemetryRules)

	local SHOWN = { "Featured", "Passes", "CatPass", "Codes" }

	describe("ShopTrackRules (shopTrack, issue 4610)", function()
		it("says which tabs were seen, in the Shop's order", function()
			expect(ShopTrackRules.tabsWord({ Featured = true }, SHOWN)).to.equal("Only Featured")
			expect(ShopTrackRules.tabsWord({ Codes = true }, SHOWN)).to.equal("Only Codes")
			expect(ShopTrackRules.tabsWord({ Codes = true, Featured = true }, SHOWN)).to.equal(
				"Featured-Codes"
			)
			expect(
				ShopTrackRules.tabsWord(
					{ Codes = true, Featured = true, Passes = true, CatPass = true },
					SHOWN
				)
			).to.equal("All tabs")
		end)

		it("keeps every word whole as a field", function()
			local seen: { [string]: boolean } = {}
			for _, tab in ShopTrackRules.TABS do
				seen[tab] = true
			end
			local longest = ShopTrackRules.tabsWord(seen, { "Another" })
			expect(TelemetryRules.cleanField(longest)).to.equal(longest)
			for _, item in ShopTrackRules.ITEMS do
				expect(TelemetryRules.cleanField(item)).to.equal(item)
			end
			for _, name in { ShopTrackRules.VISIT, ShopTrackRules.TAB, ShopTrackRules.TAP } do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
		end)

		it("counts a tab and a tap once a visit", function()
			local visit = ShopTrackRules.start("Featured", 0)
			expect(ShopTrackRules.see(visit, "Featured", 0)).to.equal(true)
			expect(ShopTrackRules.see(visit, "Passes", 2)).to.equal(true)
			expect(ShopTrackRules.see(visit, "Featured", 3)).to.equal(false)
			expect(ShopTrackRules.see(visit, "Passes", 4)).to.equal(false)
			expect(ShopTrackRules.tap(visit, "Lou", "info")).to.deepEqual({
				item = "Lou",
				tab = "Passes",
				how = "info",
			})
			expect(ShopTrackRules.tap(visit, "Lou", "info")).to.equal(nil)
			expect(ShopTrackRules.tap(visit, "Lou", "buy")).never.to.equal(nil)
		end)

		it("names the first price tapped before anything only looked into", function()
			local visit = ShopTrackRules.start("Featured", 0)
			ShopTrackRules.see(visit, "Featured", 0)
			expect(ShopTrackRules.fields(visit, SHOWN)).to.deepEqual({
				"Only Featured",
				"none",
				"none",
			})
			ShopTrackRules.tap(visit, "SecondBuilder", "info")
			expect(ShopTrackRules.fields(visit, SHOWN)[2]).to.equal("SecondBuilder")
			ShopTrackRules.see(visit, "Passes", 1)
			ShopTrackRules.tap(visit, "DoubleCoins", "buy")
			expect(ShopTrackRules.fields(visit, SHOWN)).to.deepEqual({
				"Featured-Passes",
				"DoubleCoins",
				"Passes",
			})
		end)

		it("adds up only the time the Shop itself was open", function()
			local visit = ShopTrackRules.start("Featured", 10)
			ShopTrackRules.see(visit, "Featured", 10)
			ShopTrackRules.hide(visit, 15)
			ShopTrackRules.hide(visit, 40)
			ShopTrackRules.see(visit, "CatPass", 50)
			ShopTrackRules.hide(visit, 53)
			expect(visit.seconds).to.equal(8)
		end)

		it("knows every card the Shop can draw and how its tap counts", function()
			local input: any = {
				passes = {},
				crates = { { key = "CrateOne", label = "1 crate", price = 1, crates = 1 } },
				starter = { price = 1, name = "Pack" },
				catPass = true,
				thankYouPrice = 1,
				everyPass = { price = 1, each = 2, owned = false },
			}
			for _, tab in ShopTrackRules.TABS do
				for _, entry in StoreTabRules.entries(tab, input) do
					expect(table.find(ShopTrackRules.ITEMS, entry.key)).never.to.equal(nil)
				end
			end
			local buyKind = StarterViewRules.BUY_KIND
			expect(ShopTrackRules.howOf("starter", buyKind)).to.equal("open")
			expect(ShopTrackRules.howOf(buyKind, buyKind)).to.equal("buy")
			expect(ShopTrackRules.howOf("pack", buyKind)).to.equal("buy")
			expect(ShopTrackRules.howOf("crate", buyKind)).to.equal("open")
		end)
	end)
end
