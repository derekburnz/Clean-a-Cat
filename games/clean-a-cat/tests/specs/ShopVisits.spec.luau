--!strict
-- ShopVisits (issue 4610, switch shopTrack): what it sends for what a client reports.
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local LiveFlags = require(Shared.LiveFlags)
	local Remotes = require(Shared.Remotes)
	local ShopTrackRules = require(Shared.ShopTrackRules)
	local ShopVisits = require(game:GetService("ServerScriptService").Server.Util.ShopVisits)

	-- `fn(report, sent, leave)` for one player, with the events caught in `sent` and the switch set.
	local function with(
		on: boolean,
		fn: (report: (...any) -> (), sent: { string }, leave: () -> ()) -> ()
	)
		local sent: { string } = {}
		local visits = ShopVisits.new(
			function(_who: string, name: string, _value: number, fields: { string })
				table.insert(sent, `{name}: {table.concat(fields, ", ")}`)
			end,
			function(key: string): boolean
				return if key == ShopTrackRules.FLAG
					then on
					else key == "shopTrim" or key == "codes"
			end
		)
		fn(
			function(what: any, key: any, how: any)
				visits.report("Ann", what, key, how)
			end,
			sent,
			function()
				visits.leave("Ann")
			end
		)
	end

	describe("ShopVisits (shopTrack, issue 4610)", function()
		it("ships behind a switch that starts off, with its remote listed", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ShopTrackRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, ShopTrackRules.REMOTE)).to.be.ok()
		end)

		it("sends each tab, each tap and one line for the visit", function()
			with(true, function(report, sent)
				report("tab", "Featured")
				report("tab", "Codes")
				report("tab", "Passes")
				report("tap", "Lou", "info")
				report("tap", "Lou", "buy")
				report("tap", "Lou", "buy")
				report("tap", "CatPass", "open")
				report("hidden")
				report("tab", "Passes") -- back from the CatPass: the same visit
				report("hidden")
				report("done")
				report("done")
				expect(sent).to.deepEqual({
					"shop_tab: Featured, opened_on",
					"shop_tab: Codes, went_to",
					"shop_tab: Passes, went_to",
					"shop_tap: Lou, Passes, info",
					"shop_tap: Lou, Passes, buy",
					"shop_tap: CatPass, Passes, open",
					"shop_visit: All tabs, Lou, Passes",
				})
			end)
		end)

		it("drops anything that is not on its lists, and a tap with no visit", function()
			with(true, function(report, sent)
				report("tap", "Lou", "buy")
				report("tab", "Nowhere")
				report("tab", { "Featured" })
				report(nil)
				report("buy", "Lou")
				expect(#sent).to.equal(0)
				report("tab", "Featured")
				report("tap", "SomeName", "buy")
				report("tap", "Lou", "steal")
				report("tap")
				expect(#sent).to.equal(1)
				report("done")
				expect(sent[2]).to.equal("shop_visit: Only Featured, none, none")
			end)
		end)

		it("still sends the visit of a player who leaves with the Shop open", function()
			with(true, function(report, sent, leave)
				report("tab", "Featured")
				leave()
				leave()
				expect(sent).to.deepEqual({
					"shop_tab: Featured, opened_on",
					"shop_visit: Only Featured, none, none",
				})
			end)
		end)

		it("sends nothing with the switch off", function()
			with(false, function(report, sent)
				report("tab", "Featured")
				report("tap", "Lou", "buy")
				report("done")
				expect(#sent).to.equal(0)
			end)
		end)

		it("stops a flood of visits", function()
			with(true, function(report, sent)
				for _ = 1, ShopTrackRules.VISITS_MAX + 20 do
					report("tab", "Featured")
					report("done")
				end
				expect(#sent).to.equal(2 * ShopTrackRules.VISITS_MAX)
			end)
		end)
	end)
end
