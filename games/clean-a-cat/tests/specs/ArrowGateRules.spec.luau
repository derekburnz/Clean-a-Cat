--!strict
-- ArrowGateRules (switch arrowGate, issue 4607): an arrow shows only while its task can be done and is not done.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Rules = require(Shared:WaitForChild("ArrowGateRules"))

	local function on(flag: string): boolean
		return flag == Rules.FLAG
	end
	local function off(_flag: string): boolean
		return false
	end
	local function why(can: boolean, done: boolean): Rules.Why
		return {
			can = function(): boolean
				return can
			end,
			done = function(): boolean
				return done
			end,
		}
	end

	describe("ArrowGateRules.may", function()
		it("shows only what can be done and is not done", function()
			expect(Rules.may(why(true, false), on)).to.equal(true)
			expect(Rules.may(why(false, false), on)).to.equal(false)
			expect(Rules.may(why(true, true), on)).to.equal(false)
			expect(Rules.may(why(false, true), on)).to.equal(false)
		end)
		it("never shows an arrow handed over with no Why", function()
			expect(Rules.may(nil, on)).to.equal(false)
		end)
		it("changes nothing and asks nothing with the switch off", function()
			local asked = 0
			local counted = Rules.during(function(): boolean
				asked += 1
				return false
			end)
			expect(Rules.may(counted, off)).to.equal(true)
			expect(Rules.may(nil, off)).to.equal(true)
			expect(asked).to.equal(0)
		end)
	end)

	describe("ArrowGateRules.during", function()
		it("can while there is something to do, done after", function()
			local todo = true
			local w = Rules.during(function(): boolean
				return todo
			end)
			expect(Rules.may(w, on)).to.equal(true)
			todo = false
			expect(w.done()).to.equal(true)
			expect(Rules.may(w, on)).to.equal(false)
		end)
	end)

	describe("ArrowGateRules.watch", function()
		it("sees the end within EVERY seconds, not asking every frame", function()
			local asked, todo = 0, true
			local stays = Rules.watch({
				can = function(): boolean
					asked += 1
					return todo
				end,
				done = function(): boolean
					return false
				end,
			}, on)
			expect(stays(10)).to.equal(true)
			expect(stays(10 + Rules.EVERY / 2)).to.equal(true)
			expect(asked).to.equal(1)
			todo = false
			expect(stays(10 + Rules.EVERY)).to.equal(false)
		end)
	end)
end
