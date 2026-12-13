--!strict
return function()
	local EventFunnelRules = require(game:GetService("ReplicatedStorage").Shared.EventFunnelRules)

	describe("EventFunnelRules (issue 2987)", function()
		it("has five short step names", function()
			expect(#EventFunnelRules.STEPS).to.equal(5)
			for _, name in EventFunnelRules.STEPS do
				expect(string.match(name, "^[a-z][a-z0-9_]*$") ~= nil).to.equal(true)
			end
		end)

		it("fills in every earlier step not yet logged, in order", function()
			local logged: { [string]: boolean } = {}
			expect(EventFunnelRules.due(logged, "booth_opened")).to.deepEqual({ 1, 2, 3 })
			logged[EventFunnelRules.key(1)] = true
			expect(EventFunnelRules.due(logged, "booth_opened")).to.deepEqual({ 2, 3 })
		end)

		it("sends nothing for a step already logged or a name that is no step", function()
			local logged: { [string]: boolean } = { [EventFunnelRules.key(2)] = true }
			expect(EventFunnelRules.due(logged, "first_bells")).to.deepEqual({})
			expect(EventFunnelRules.due(logged, "nope")).to.deepEqual({})
		end)

		it(
			"counts the first and third bells buys as steps, and stops counting after three",
			function()
				local logged: { [string]: boolean } = {}
				expect(EventFunnelRules.countBuy(logged)).to.equal("first_bell_buy")
				expect(EventFunnelRules.countBuy(logged)).to.equal(nil)
				expect(EventFunnelRules.countBuy(logged)).to.equal("third_bell_buy")
				expect(EventFunnelRules.countBuy(logged)).to.equal(nil)
				expect(logged[EventFunnelRules.buyKey(3)]).to.equal(true)
				expect(logged[EventFunnelRules.buyKey(4)]).to.equal(nil)
			end
		)

		it("keys its marks apart from the steps", function()
			expect(EventFunnelRules.key(1)).to.equal("event_v1:1")
			expect(EventFunnelRules.buyKey(1)).to.equal("event_v1:buy1")
		end)
	end)
end
