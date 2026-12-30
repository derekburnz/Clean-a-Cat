--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GamepadNavViewRules = require(Shared:WaitForChild("GamepadNavViewRules"))

local WINDOW = { x = 100, y = 50, w = 600, h = 300 }

return function()
	describe("GamepadNavViewRules.before", function()
		it("reads the top row first, then left to right", function()
			local high = { x = 500, y = 60, w = 50, h = 50 }
			local low = { x = 110, y = 200, w = 50, h = 50 }
			expect(GamepadNavViewRules.before(high, low)).to.equal(true)
			expect(GamepadNavViewRules.before(low, high)).to.equal(false)
		end)

		it("counts tops a few px apart as one row", function()
			local left = { x = 110, y = 66, w = 50, h = 50 }
			local right = { x = 300, y = 60, w = 50, h = 50 }
			expect(GamepadNavViewRules.before(left, right)).to.equal(true)
		end)
	end)

	describe("GamepadNavViewRules.pick", function()
		it("takes the marked button over reading order", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 110, y = 60, w = 50, h = 50 },
				{ x = 300, y = 250, w = 120, h = 50, marked = true },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("takes the first in reading order, leaving out the X", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 640, y = 55, w = 50, h = 50, close = true },
				{ x = 300, y = 150, w = 120, h = 50 },
				{ x = 120, y = 152, w = 120, h = 50 },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(3)
		end)

		it("leaves out a tap catcher as big as the window", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 100, y = 50, w = 600, h = 300 },
				{ x = 300, y = 250, w = 120, h = 50 },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("falls back on the X when it is the only button", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 640, y = 55, w = 50, h = 50, close = true },
				{ x = 100, y = 50, w = 600, h = 300 },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(1)
		end)

		it("skips empty boxes and gives nil for nothing", function()
			expect(GamepadNavViewRules.pick({ { x = 110, y = 60, w = 0, h = 0 } }, WINDOW)).to.equal(
				nil
			)
			expect(GamepadNavViewRules.pick({}, WINDOW)).to.equal(nil)
		end)
	end)

	describe("GamepadNavViewRules paid buttons (gamepadSafeBuy, issue 3006)", function()
		it("passes over a Robux buy for the next button", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 110, y = 60, w = 120, h = 50, paid = true },
				{ x = 300, y = 250, w = 120, h = 50 },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("takes the X over a Robux buy", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 300, y = 250, w = 160, h = 50, paid = true },
				{ x = 640, y = 55, w = 50, h = 50, close = true },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("never takes a marked Robux buy first", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 300, y = 250, w = 160, h = 50, paid = true, marked = true },
				{ x = 640, y = 55, w = 50, h = 50, close = true },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("takes a Robux buy only when nothing else shows", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 300, y = 250, w = 160, h = 50, paid = true },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(1)
		end)

		it("reads a Robux price from the spoken words or the text", function()
			expect(GamepadNavViewRules.paid("Buy Lou for 199 Robux", nil)).to.equal(true)
			expect(GamepadNavViewRules.paid(nil, "99 Robux · Get pack")).to.equal(true)
			expect(GamepadNavViewRules.paid("See the chances of Snow Crate, 49 Robux", "")).to.equal(
				false
			)
			expect(GamepadNavViewRules.paid("Hire Jo for 300 coins", "Hire")).to.equal(false)
		end)
	end)

	describe("GamepadNavViewRules aside buttons (padStart)", function()
		it("passes over a tab or a rename for the button that does something", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 110, y = 60, w = 120, h = 50, aside = true },
				{ x = 300, y = 250, w = 120, h = 50 },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("takes one before the X when nothing else shows", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 640, y = 55, w = 50, h = 50, close = true },
				{ x = 110, y = 60, w = 120, h = 50, aside = true },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(2)
		end)

		it("stays in view: a tab or the X before a button the list has to scroll to", function()
			local list: { GamepadNavViewRules.Candidate } = {
				{ x = 110, y = 100, w = 120, h = 50, paid = true },
				{ x = 110, y = 900, w = 120, h = 50, far = true },
				{ x = 640, y = 55, w = 50, h = 50, close = true },
			}
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(3)
			table.insert(list, { x = 110, y = 60, w = 120, h = 50, aside = true })
			expect(GamepadNavViewRules.pick(list, WINDOW)).to.equal(4)
		end)

		it("knows a button whose middle is outside its list", function()
			local list = { x = 100, y = 100, w = 400, h = 300 }
			expect(GamepadNavViewRules.far({ x = 110, y = 380, w = 50, h = 60 }, list)).to.equal(
				true
			)
			expect(GamepadNavViewRules.far({ x = 110, y = 360, w = 50, h = 60 }, list)).to.equal(
				false
			)
		end)

		it("knows them by name and by the row of tabs", function()
			expect(GamepadNavViewRules.aside("Rename", false)).to.equal(true)
			expect(GamepadNavViewRules.aside("Cats", true)).to.equal(true)
			expect(GamepadNavViewRules.aside("PageRight", false)).to.equal(true)
			expect(GamepadNavViewRules.aside("Hire", false)).to.equal(false)
		end)
	end)
end
