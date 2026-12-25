--!strict
return function()
	local Settle = require(game:GetService("ReplicatedStorage").Shared.Settle)

	local function on(): boolean
		return true
	end

	describe("Settle (settleLoop, issue 4519)", function()
		it("runs again after a change of its own until nothing moves", function()
			local at, depth, deepest = 0, 0, 0
			local listener: () -> ()
			listener = Settle.wrap(function()
				depth += 1
				deepest = math.max(deepest, depth)
				if at < 3 then
					at += 1
					listener() -- its own write calls it
				end
				depth -= 1
			end, on)
			listener()
			expect(at).to.equal(3)
			expect(deepest).to.equal(1)
		end)

		it("stops a piece that flips between two places", function()
			local runs = 0
			local listener: () -> ()
			listener = Settle.wrap(function()
				runs += 1
				listener()
			end, on)
			listener()
			expect(runs).to.equal(Settle.ROUNDS)
			listener() -- the next change is heard again
			expect(runs).to.equal(Settle.ROUNDS * 2)
		end)

		it("is the listener itself while the switch is off", function()
			local at = 0
			local listener: () -> ()
			listener = Settle.wrap(function()
				if at < 12 then
					at += 1
					listener()
				end
			end, function()
				return false
			end)
			listener()
			expect(at).to.equal(12)
		end)

		it("hears the next change after an error", function()
			local bad = true
			local runs = 0
			local listener = Settle.wrap(function()
				runs += 1
				if bad then
					error("once")
				end
			end, on)
			expect((pcall(listener))).to.equal(false)
			bad = false
			listener()
			expect(runs).to.equal(2)
		end)
	end)
end
