--!strict
return function()
	local VisitFunnelRules = require(game:GetService("ReplicatedStorage").Shared.VisitFunnelRules)
	local TelemetryRules = require(game:GetService("ReplicatedStorage").Shared.TelemetryRules)

	describe("VisitFunnelRules (visitFunnel, issue 4532)", function()
		it("has the marks Derek asked for, in order", function()
			expect(table.concat(VisitFunnelRules.STEPS, ",")).to.equal(
				"joined,stayed_1m,stayed_2m,stayed_3m,stayed_4m,stayed_5m,stayed_6m,stayed_7m,stayed_8m,stayed_9m,"
					.. "stayed_10m,stayed_15m,stayed_20m,stayed_30m,stayed_1h"
			)
			for _, name in VisitFunnelRules.STEPS do
				expect(TelemetryRules.validName(name)).to.equal(true)
			end
		end)

		it("sends joined at once and each mark once, at its minute", function()
			local logged = 0
			local at: { number } = {}
			for seconds = 0, 4000 do
				for _, step in VisitFunnelRules.due(logged, seconds) do
					expect(step).to.equal(logged + 1)
					logged = step
					table.insert(at, seconds // 60)
					if step > 1 then
						expect(seconds % 60).to.equal(0)
					end
				end
			end
			expect(at).to.deepEqual({ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 30, 60 })
		end)

		it("sends every mark passed since the last look", function()
			expect(VisitFunnelRules.due(1, 59)).to.deepEqual({})
			expect(VisitFunnelRules.due(1, 185)).to.deepEqual({ 2, 3, 4 })
			expect(VisitFunnelRules.due(15, 99999)).to.deepEqual({})
		end)

		it("never starts for a visit already past its first minute", function()
			expect(VisitFunnelRules.due(0, 59)).to.deepEqual({ 1 })
			expect(VisitFunnelRules.due(0, 60)).to.deepEqual({})
			expect(VisitFunnelRules.due(0, 1300)).to.deepEqual({})
		end)
	end)
end
