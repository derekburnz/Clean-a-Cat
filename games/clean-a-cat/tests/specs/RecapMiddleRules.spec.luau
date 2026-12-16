--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local RecapCalmRules = require(Shared:WaitForChild("RecapCalmRules"))
local RecapMiddleRules = require(Shared:WaitForChild("RecapMiddleRules"))

return function()
	describe("RecapMiddleRules", function()
		it("is off by default (issue 3223)", function()
			expect(LiveFlags.OFF_BY_DEFAULT[RecapMiddleRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, RecapMiddleRules.FLAG) ~= nil).to.equal(true)
		end)

		it("needs recapCalm too", function()
			local function only(...: string): (string) -> boolean
				local names = { ... }
				return function(name: string): boolean
					return table.find(names, name) ~= nil
				end
			end
			expect(RecapMiddleRules.on(only("recapMiddle", "recapCalm"))).to.equal(true)
			expect(RecapMiddleRules.on(only("recapMiddle"))).to.equal(false)
			expect(RecapMiddleRules.on(only("recapCalm"))).to.equal(false)
		end)

		it("grows the card with a phone's room, its X still on the screen", function()
			-- Studio's iPhone 14 game view: 749 x 330 under the top bar, the wide short card
			local ref = RecapCalmRules.refHeight(56, 14, 40, 34, 60)
			local scale = RecapMiddleRules.scale(0.75, true, 749, 330, 880, ref)
			expect(scale > 0.75).to.equal(true)
			local out, edge = RecapMiddleRules.X_OUT, RecapMiddleRules.EDGE
			expect((880 + 2 * out) * scale <= 749 - 2 * edge + 0.001).to.equal(true)
			expect((ref + 2 * out) * scale <= 330 - 2 * edge + 0.001).to.equal(true)
		end)

		it("never shrinks the card and never grows it past the cap", function()
			-- a 667 x 375 phone: the wide card is already as wide as the room
			expect(RecapMiddleRules.scale(0.75, true, 667, 317, 841, 356)).to.equal(0.75)
			expect(RecapMiddleRules.scale(0.75, true, 4000, 4000, 880, 356)).to.equal(
				0.75 * RecapMiddleRules.GROW_MAX
			)
		end)

		it("leaves a big screen's card at the screen's scale", function()
			expect(RecapMiddleRules.scale(1, false, 1920, 1022, 760, 400)).to.equal(1)
			expect(RecapMiddleRules.scale(0, true, 749, 330, 880, 356)).to.equal(0)
		end)

		it("pads the rows so every card is as tall as the four row card", function()
			local ref = RecapCalmRules.refHeight(56, 14, 40, 34, 60)
			-- the same sizes: four rows and their three gaps
			expect(RecapMiddleRules.rowsMin(ref, 56, 14, 40, 60)).to.equal(4 * 34 + 3 * 6)
			-- the slimmer look of a card with many rows: more room for the rows
			expect(RecapMiddleRules.rowsMin(ref, 46, 14, 32, 60) > 4 * 34 + 3 * 6).to.equal(true)
			-- taller already: nothing to pad
			expect(RecapMiddleRules.rowsMin(100, 56, 14, 40, 60)).to.equal(0)
		end)

		it("finds the room's middle", function()
			local middle = RecapMiddleRules.middle(Vector2.new(47, 58), Vector2.new(750, 332))
			expect(middle.X).to.equal(47 + 375)
			expect(middle.Y).to.equal(58 + 166)
		end)
	end)
end
