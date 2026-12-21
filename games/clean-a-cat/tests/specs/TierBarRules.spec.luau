--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local TierBarRules = require(Shared:WaitForChild("TierBarRules"))

	local function row(id: string, state: string, tier: number?): BuildViewRules.Row
		return {
			kind = "build",
			id = id,
			name = id,
			say = "",
			state = state,
			icon = "",
			tier = tier,
		}
	end

	describe("TierBarRules.pick", function()
		it("finds the tier up that is not built, and nothing when none waits", function()
			local tub = row("SecondTub", "buy")
			local up = row("SpaTier2", "locked", 2)
			expect(TierBarRules.pick({ tub, up })).to.equal(up)
			expect(TierBarRules.pick({ tub, row("SpaTier2", "done", 2) })).to.equal(nil)
			expect(TierBarRules.pick({ tub })).to.equal(nil)
		end)
	end)

	describe("TierBarRules.progress", function()
		it("counts the pieces built while it waits", function()
			local up = row("SpaTier2", "locked", 2)
			up.pieces = {
				{ number = 1, icon = "", done = true },
				{ number = 2, icon = "", done = false },
				{ number = 3, icon = "", done = true },
			}
			local done, total = TierBarRules.progress(up)
			expect(done).to.equal(2)
			expect(total).to.equal(3)
		end)
		it("is full once it can be built", function()
			local done, total = TierBarRules.progress(row("SpaTier2", "buy", 2))
			expect(done).to.equal(total)
		end)
		it(
			"counts the tier up's own pieces once they stand, with levelEvery (issue 3706)",
			function()
				local done, total = TierBarRules.progress(row("SpaTier2", "buy", 2), true)
				expect(done).to.equal(3)
				expect(total).to.equal(3)
				local busyDone, busyTotal =
					TierBarRules.progress(row("SpaTier3", "building", 3), true)
				expect(busyDone).to.equal(4)
				expect(busyTotal).to.equal(4)
				local oldDone, oldTotal = TierBarRules.progress(row("SpaTier2", "buy", 2))
				expect(oldDone).to.equal(1)
				expect(oldTotal).to.equal(1)
			end
		)
		it("counts what it needs when no piece list shows", function()
			local up = row("SpaTier2", "locked", 2)
			up.lockIcons = { "a", "b" }
			local done, total = TierBarRules.progress(up)
			expect(done).to.equal(0)
			expect(total).to.equal(2)
		end)
	end)

	describe("TierBarRules.without", function()
		it("leaves the tier up out of the list and keeps the rest in order", function()
			local a, up, b = row("A", "buy"), row("SpaTier2", "locked", 2), row("B", "locked")
			local out = TierBarRules.without({ a, up, b }, up)
			expect(#out).to.equal(2)
			expect(out[1]).to.equal(a)
			expect(out[2]).to.equal(b)
		end)
	end)
end
