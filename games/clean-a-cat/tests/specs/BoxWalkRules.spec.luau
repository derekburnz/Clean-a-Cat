--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BoxPointRules = require(Shared:WaitForChild("BoxPointRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local OpeningTipRules = require(Shared:WaitForChild("OpeningTipRules"))
	local Rules = require(Shared:WaitForChild("BoxWalkRules"))

	local BOX = Vector3.new(0, 0.5, -30.6) -- SpaLayout's SpotBox
	local START = Vector3.new(-5, 3, -27) -- and SpotOpening, at a player's middle

	describe("BoxWalkRules (boxWalkOpen, issue 4724)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[Rules.FLAG]).to.equal(true)
		end)

		it("opens nothing for a player who stands at the start spot", function()
			expect(Rules.opens(true, BOX, START, false)).to.equal(false)
		end)

		it("opens after a step or two toward the box, at any height", function()
			local near = START:Lerp(Vector3.new(BOX.X, 3, BOX.Z), 0.3)
			expect(Rules.opens(true, BOX, near, false)).to.equal(true)
			expect(Rules.opens(true, BOX, near + Vector3.new(0, 7, 0), false)).to.equal(true)
		end)

		it("waits for the landing, the character, a closed window and the switch", function()
			expect(Rules.opens(true, nil, BOX, false)).to.equal(false)
			expect(Rules.opens(true, BOX, nil, false)).to.equal(false)
			expect(Rules.opens(true, BOX, BOX, true)).to.equal(false)
			expect(Rules.opens(false, BOX, BOX, false)).to.equal(false)
		end)

		it("says walk, then take, in the tips' own places", function()
			expect(OpeningTipRules.WALK_FLAG).to.equal(Rules.FLAG)
			local function on(flag: string): boolean
				return flag == Rules.FLAG or flag == OpeningTipRules.BOX_FLAG
			end
			local function off(flag: string): boolean
				return flag == OpeningTipRules.BOX_FLAG
			end
			expect(OpeningTipRules.open(on).say).to.equal(OpeningTipRules.WALK_SAY)
			expect(OpeningTipRules.pick(on).say).to.equal(OpeningTipRules.TAKE_SAY)
			expect(OpeningTipRules.open(on).step).to.equal(OpeningTipRules.open(off).step)
			expect(OpeningTipRules.pick(on).step).to.equal(OpeningTipRules.pick(off).step)
			expect(OpeningTipRules.open(off).say).to.equal("Open the box")
			expect(OpeningTipRules.pick(off).say).to.equal("Pick him up")
		end)

		it("keeps the word over the arrow readable on the smallest arrow", function()
			local tall, text = BoxPointRules.words(BoxPointRules.LEAST)
			expect(text >= 18).to.equal(true)
			expect(tall > text).to.equal(true)
		end)
	end)
end
