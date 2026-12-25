--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local OfferBesideRules = require(Shared:WaitForChild("OfferBesideRules"))

return function()
	describe("OfferBesideRules (offerBeside, issue 4579)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, OfferBesideRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[OfferBesideRules.FLAG]).to.equal(true)
		end)

		it("moves the offers on a touch screen only, with the switches it stands on", function()
			local function with(off: string?): (key: string) -> boolean
				return function(key: string): boolean
					return key ~= off
				end
			end
			expect(OfferBesideRules.on(with(nil), true, true)).to.equal(true)
			expect(OfferBesideRules.on(with(nil), false, true)).to.equal(true)
			expect(OfferBesideRules.on(with(nil), false, false)).to.equal(false)
			expect(OfferBesideRules.on(with("offerBeside"), true, true)).to.equal(false)
			expect(OfferBesideRules.on(with("boostBeside"), true, true)).to.equal(false)
			expect(OfferBesideRules.on(with("hudQuick"), false, true)).to.equal(false)
			expect(OfferBesideRules.on(with("phoneMenu"), true, true)).to.equal(false)
			expect(OfferBesideRules.on(with("phoneMenu"), false, true)).to.equal(true)
		end)

		it("stands left of the 2x money, or under the menu's line with no room there", function()
			local right, top = OfferBesideRules.spot(600, 4, 60, 210, 112, 660)
			expect(right).to.equal(592)
			expect(top).to.equal(4)
			right, top = OfferBesideRules.spot(450, 4, 130, 350, 56, 520)
			expect(right).to.equal(442)
			expect(top).to.equal(62)
			-- never over the goal card
			right = OfferBesideRules.spot(450, 4, 130, 350, 56, 430)
			expect(right).to.equal(422)
			right, top = OfferBesideRules.spot(450, 4, 130, nil, nil, nil)
			expect(top).to.equal(4)
		end)

		it("closes the menu's line up only as far as its words allow", function()
			expect(OfferBesideRules.lineGap(36, 12, 1000, 6, 41)).to.equal(36)
			expect(OfferBesideRules.lineGap(36, 12, 346, 6, 41)).to.equal(20)
			expect(OfferBesideRules.lineGap(36, 12, 250, 6, 41)).to.equal(12)
			expect(OfferBesideRules.lineGap(36, 12, 10, 1, 41)).to.equal(36)
			expect(OfferBesideRules.lineGap(8, 12, 250, 6, 41)).to.equal(8)
		end)
	end)
end
