--!strict
-- ShopFunnel (issue 4711, switch shopFunnelV2): which purchase prompts belong to a Shop visit.
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local LiveFlags = require(Shared.LiveFlags)
	local ShopTrackRules = require(Shared.ShopTrackRules)
	local TelemetryRules = require(Shared.TelemetryRules)
	local ShopFunnel = require(game:GetService("ServerScriptService").Server.Util.ShopFunnel)

	-- One player's funnel: `steps` holds "visit:step name" for each step sent, visits numbered as they come.
	local function make(on: boolean?)
		local steps: { string } = {}
		local visits: { [string]: number } = {}
		local count = 0
		local made = 0
		local funnel = ShopFunnel.new(function(_who: string, session: string, step: number): boolean
			if visits[session] == nil then
				count += 1
				visits[session] = count
			end
			table.insert(steps, `{visits[session]}:{ShopTrackRules.STEPS[step]}`)
			return true
		end, function(key: string): boolean
			return key == ShopTrackRules.FUNNEL_FLAG and on ~= false
		end, function(): string
			made += 1
			return `visit{made}`
		end)
		return {
			steps = steps,
			report = function(what: any, key: any, how: any)
				funnel.report("Ann", what, key, how)
			end,
			purchase = function(key: string, what: any, place: string?): string?
				return funnel.purchase("Ann", key, what, place)
			end,
			leave = function()
				funnel.leave("Ann")
			end,
		}
	end

	describe("ShopFunnel (shopFunnelV2, issue 4711)", function()
		it("ships behind a switch that starts off, with names Roblox takes", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ShopTrackRules.FUNNEL_FLAG]).to.equal(true)
			expect(ShopTrackRules.FUNNEL).never.to.equal(TelemetryRules.SHOP)
			for _, name in { ShopTrackRules.FUNNEL, table.unpack(ShopTrackRules.STEPS) } do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
		end)

		it("counts no prompt after the Shop closed (the x2 coins button)", function()
			local ann = make()
			ann.report("tab", "Featured")
			ann.report("hidden")
			ann.report("done")
			expect(ann.purchase("DoubleCoins", "prompt")).to.equal("other")
			expect(ann.purchase("DoubleCoins", "granted")).to.equal("other")
			expect(ann.steps).to.deepEqual({ "1:shop_opened" })
		end)

		it("counts no prompt with no visit at all", function()
			local ann = make()
			expect(ann.purchase("FinishSmall", "prompt")).to.equal("other")
			expect(ann.purchase("FinishSmall", "cancelled")).to.equal("other")
			expect(#ann.steps).to.equal(0)
		end)

		it("keeps the place a prompt named for its answer, outside the Shop's visit", function()
			local ann = make()
			ann.report("tab", "Featured")
			expect(ann.purchase("DoubleCoins", "prompt", "recap")).to.equal("recap")
			expect(ann.purchase("DoubleCoins", "cancelled")).to.equal("recap")
			expect(ann.purchase("DoubleCoins", "prompt", "short_build")).to.equal("short_build")
			expect(ann.purchase("DoubleCoins", "granted")).to.equal("short_build")
			expect(ann.purchase("DoubleCoins", "prompt")).to.equal("shop") -- the next one names none
			expect(ann.purchase("DoubleCoins", "cancelled")).to.equal("shop")
			expect(ann.steps).to.deepEqual({ "1:shop_opened", "1:prompt_shown" })
		end)

		it("counts a price tapped in the Shop once a visit", function()
			local ann = make()
			ann.report("tab", "Featured")
			ann.report("tap", "Lou", "buy")
			expect(ann.purchase("Lou", "prompt")).to.equal("shop")
			expect(ann.purchase("Lou", "cancelled")).to.equal("shop")
			ann.report("tap", "Lou", "buy")
			expect(ann.purchase("Lou", "prompt")).to.equal("shop")
			expect(ann.purchase("Lou", "granted")).to.equal("shop")
			expect(ann.steps).to.deepEqual({
				"1:shop_opened",
				"1:item_tapped",
				"1:prompt_shown",
				"1:bought",
			})
		end)

		it("keeps a window the Shop opened in the visit", function()
			local ann = make()
			ann.report("tab", "Featured")
			ann.report("tap", "CatPass", "open")
			ann.report("hidden")
			expect(ann.purchase("CatPassSeason", "prompt")).to.equal("shop")
			expect(ann.steps[3]).to.equal("1:prompt_shown")
		end)

		it("leaves out a window that is not the Shop's until the Shop shows again", function()
			local ann = make()
			ann.report("tab", "Featured")
			ann.report("hidden")
			ann.report("away")
			expect(ann.purchase("FinishSmall", "prompt")).to.equal("other")
			ann.report("tab", "Featured")
			expect(ann.purchase("Lou", "prompt")).to.equal("shop")
			expect(ann.steps).to.deepEqual({ "1:shop_opened", "1:prompt_shown" })
		end)

		it("counts a buy that comes after the Shop closed for the visit that asked", function()
			local ann = make()
			ann.report("tab", "Featured")
			ann.purchase("Lou", "prompt")
			ann.report("hidden")
			ann.report("done")
			ann.report("tab", "Featured")
			expect(ann.purchase("Lou", "granted")).to.equal("shop")
			expect(ann.steps).to.deepEqual({
				"1:shop_opened",
				"1:prompt_shown",
				"2:shop_opened",
				"1:bought",
			})
		end)

		it(
			"does not give a prompt from elsewhere to the visit that asked for the same item before",
			function()
				local ann = make()
				ann.report("tab", "Featured")
				ann.purchase("DoubleCoins", "prompt")
				ann.report("done")
				ann.purchase("DoubleCoins", "prompt")
				expect(ann.purchase("DoubleCoins", "granted")).to.equal("other")
				expect(table.find(ann.steps, "1:bought")).to.equal(nil)
			end
		)

		it("drops words not on its lists, and forgets a player who leaves", function()
			local ann = make()
			ann.report("tab", "Nowhere")
			ann.report("tap", "Lou", "buy")
			expect(#ann.steps).to.equal(0)
			ann.report("tab", "Featured")
			ann.report("tap", "SomeName", "buy")
			ann.report("tap", "Lou", "steal")
			expect(#ann.steps).to.equal(1)
			ann.leave()
			expect(ann.purchase("Lou", "prompt")).to.equal("other")
		end)

		it("sends nothing and names no place with the switch off", function()
			local ann = make(false)
			ann.report("tab", "Featured")
			expect(ann.purchase("Lou", "prompt")).to.equal(nil)
			expect(#ann.steps).to.equal(0)
		end)
	end)
end
