--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShowHowRules = require(Shared:WaitForChild("ShowHowRules")) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any

	describe("ShowHowRules (issue 1232)", function()
		it("waits longer once the step has begun, and never while a finger is down", function()
			expect(ShowHowRules.due("dirty", 0, false, false, 3.9)).to.equal(false)
			expect(ShowHowRules.due("dirty", 0, false, false, 4)).to.equal(true)
			expect(ShowHowRules.due("clean", 0, true, false, 5)).to.equal(false)
			expect(ShowHowRules.due("clean", 0, true, false, 6)).to.equal(true)
			expect(ShowHowRules.due("styled", 0, false, true, 60)).to.equal(false)
		end)

		it("shows only the steps it has a motion for", function()
			expect(ShowHowRules.due(nil, 0, false, false, 60)).to.equal(false)
			expect(ShowHowRules.due("fluffed", 0, false, false, 60)).to.equal(false)
			expect(ShowHowRules.due("done", 0, false, false, 60)).to.equal(false)
		end)

		it("moves in circles, strokes down and taps", function()
			local a = ShowHowRules.at("circles", 0)
			local b = ShowHowRules.at("circles", 0.55)
			expect(math.abs(a.X + b.X) < 0.01).to.equal(true) -- half a loop is the other side
			local top, pressedTop = ShowHowRules.at("strokes", 0)
			local low = ShowHowRules.at("strokes", 0.69)
			expect(low.Y > top.Y).to.equal(true)
			expect(pressedTop).to.equal(1)
			local _, lifted = ShowHowRules.at("strokes", 0.85)
			expect(lifted).to.equal(0)
			local _, down = ShowHowRules.at("tap", 0.45)
			local _, up = ShowHowRules.at("tap", 0.1)
			expect(down).to.equal(1)
			expect(up).to.equal(0)
		end)

		it("ships behind its switch, off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[ShowHowRules.FLAG]).to.equal(true)
		end)

		it("hides under an open window only with showHowClear on (issue 1375)", function()
			expect(table.find(LiveFlags.KEYS, ShowHowRules.CLEAR_FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[ShowHowRules.CLEAR_FLAG]).to.equal(true)
			expect(ShowHowRules.covered(true, true)).to.equal(true)
			expect(ShowHowRules.covered(true, false)).to.equal(false)
			expect(ShowHowRules.covered(false, true)).to.equal(false)
		end)
	end)
end
