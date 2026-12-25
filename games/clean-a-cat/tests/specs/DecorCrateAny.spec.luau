--!strict
-- decorAny (issue 4522): a Decor Crate gives any of its pieces not built yet, in a new spa too.
return function()
	local BuildRules = require(game:GetService("ReplicatedStorage").Shared.BuildRules)
	local BuildViewRules = require(game:GetService("ReplicatedStorage").Shared.BuildViewRules)
	local DecorCrateRules = require(game:GetService("ReplicatedStorage").Shared.DecorCrateRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local TownStallRules = require(game:GetService("ReplicatedStorage").Shared.TownStallRules)

	local function all(_key: string): boolean
		return true
	end

	local function pool(stations: { [string]: boolean }, anyOrder: boolean): { string }
		local out: { string } = {}
		for _, id in TownStallRules.decorCrateShown(all) do
			if BuildRules.canGive(stations, id, all, anyOrder) then
				table.insert(out, id)
			end
		end
		return out
	end

	describe("decorAny (issue 4522)", function()
		it("ships behind a switch that starts off", function()
			expect(LiveFlags.OFF_BY_DEFAULT[DecorCrateRules.ANY_FLAG]).to.equal(true)
		end)

		it("gives a new spa every piece, where the build order gave none", function()
			expect(#pool({}, false)).to.equal(0)
			expect(#pool({}, true)).to.equal(#TownStallRules.DECOR_CRATE_POOL)
		end)

		it("leaves out only what is built, down to none", function()
			local built: { [string]: boolean } = {}
			for index, id in TownStallRules.DECOR_CRATE_POOL do
				built[id] = true
				local left = pool(built, true)
				expect(#left).to.equal(#TownStallRules.DECOR_CRATE_POOL - index)
				expect(table.find(left, id)).to.equal(nil)
			end
		end)

		it("never gives something that is no build", function()
			expect(BuildRules.canGive({}, "Nope", all, true)).to.equal(false)
		end)

		it(
			"keeps the Build window on the first piece not built when a later one came early",
			function()
				local chain: BuildViewRules.Chain = {
					name = "Decor",
					ids = table.clone(TownStallRules.DECOR_CRATE_POOL) :: { string },
					unit = "tiers",
					base = 0,
				}
				local offered: { [string]: boolean } = {}
				for _, id in chain.ids do
					offered[id] = true
				end
				expect(BuildViewRules.chainStep(chain, { Chandelier = true }, offered)).to.equal(
					chain.ids[1]
				)
				expect(
					BuildViewRules.chainStep(
						chain,
						{ [chain.ids[1]] = true, [chain.ids[2]] = true, Chandelier = true },
						offered
					)
				).to.equal(chain.ids[3])
			end
		)
	end)
end
