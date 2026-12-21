--!strict
-- The Snow Crate's card and booth row (switch snowCrate, issue 2674; spec features/snow-crate.md).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BellViewRules = require(Shared:WaitForChild("BellViewRules"))
local BonusPicRules = require(Shared:WaitForChild("BonusPicRules"))
local CrateShelfRules = require(Shared:WaitForChild("CrateShelfRules"))

local function off(_flag: string): boolean
	return false
end

local function cards(counts: { [string]: number }, snowEvent: boolean): { CrateShelfRules.Card }
	return CrateShelfRules.cards({
		counts = counts,
		owned = { Flurry = true },
		types = true,
		kinds = true,
		snowEvent = snowEvent,
		isOn = off,
	})
end

local function find(list: { CrateShelfRules.Card }, kind: string): (CrateShelfRules.Card?, number?)
	for index, card in list do
		if card.kind == kind then
			return card, index
		end
	end
	return nil, nil
end

return function()
	describe("Snow Crate card (snowCrate, issue 2674)", function()
		it("sits after Royal, faded with its bells price during the event", function()
			local list = cards({}, true)
			local card, at = find(list, "snow")
			local _, royal = find(list, "good")
			expect(card ~= nil).to.equal(true)
			expect(at).to.equal((royal :: number) + 1)
			local snow = card :: CrateShelfRules.Card
			expect(snow.name).to.equal("Snow Crate")
			expect(snow.canOpen).to.equal(false)
			expect(snow.fromIcon).to.equal("WinterBell")
			expect(snow.fromText).to.equal("500")
			expect(snow.does).to.equal("bells")
			expect(snow.doesIcon).to.equal("WinterBell")
			expect(snow.doesText).to.equal("More bells")
			expect(snow.rare).to.equal("12%")
			expect(#snow.pets).to.equal(8)
		end)

		it("hides after the event unless one is held", function()
			expect(find(cards({}, false), "snow")).to.equal(nil)
			local held = find(cards({ snow = 2 }, false), "snow") :: CrateShelfRules.Card
			expect(held.count).to.equal(2)
			expect(held.canOpen).to.equal(true)
			expect(CrateShelfRules.rollTitle("snow", true, true)).to.equal("Opening Snow Crate")
		end)

		it("puts the bell picture on a Snow pet's bonus line", function()
			expect(BonusPicRules.of("+15% bells")).to.equal("WinterBell")
			expect(BonusPicRules.of("+10% tips")).to.equal("Coins")
		end)
	end)

	describe("Snow Crate booth row (snowCrate, issue 2674)", function()
		it("shows only with the switch on, the event running and the count sent", function()
			expect(BellViewRules.snow(false, true, 0, 900, "Crate", "12%")).to.equal(nil)
			expect(BellViewRules.snow(true, false, 0, 900, "Crate", "12%")).to.equal(nil)
			expect(BellViewRules.snow(true, true, nil, 900, "Crate", "12%")).to.equal(nil)
		end)

		it("says 2 of 4, the price and whether the bells cover it", function()
			local r =
				BellViewRules.snow(true, true, 2, 900, "Crate", "12%") :: BellViewRules.SnowRow
			expect(r.bought).to.equal(2)
			expect(r.max).to.equal(4)
			expect(r.priceText).to.equal("500")
			expect(r.afford).to.equal(true)
			expect(r.full).to.equal(false)
			expect(r.rare).to.equal("Epic+ 12%")
			local poor =
				BellViewRules.snow(true, true, 0, 499, "Crate", "12%") :: BellViewRules.SnowRow
			expect(poor.afford).to.equal(false)
			local all =
				BellViewRules.snow(true, true, 4, 9000, "Crate", "12%") :: BellViewRules.SnowRow
			expect(all.full).to.equal(true)
			expect(all.afford).to.equal(false)
			expect(all.capped).to.equal(true)
		end)

		it("is never full and shows no count with snowNoCap (issue 3751)", function()
			local r =
				BellViewRules.snow(true, true, 7, 900, "Crate", "12%", true) :: BellViewRules.SnowRow
			expect(r.capped).to.equal(false)
			expect(r.full).to.equal(false)
			expect(r.afford).to.equal(true)
			expect(r.bought).to.equal(7)
			expect(r.say).to.equal("Snow Crate")
		end)
	end)
end
