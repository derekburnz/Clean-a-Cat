--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FinishPillRules = require(Shared:WaitForChild("FinishPillRules"))
local FinishRules = require(Shared:WaitForChild("FinishRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

local function only(...: string): (flag: string) -> boolean
	local on: { [string]: boolean } = {}
	for _, flag in { ... } do
		on[flag] = true
	end
	return function(flag: string): boolean
		return on[flag] == true
	end
end

local PRICES: { [string]: number } = { FinishTier1 = 5, FinishTier2 = 15, FinishTier3 = 35 }
local function priceOf(key: string): number?
	return PRICES[key]
end

return function()
	describe("FinishPillRules", function()
		it("is a switch that is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[FinishPillRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, FinishPillRules.FLAG) ~= nil).to.equal(true)
		end)

		it(
			"is active only with Finish now, the pinned pills and the Build window on as well",
			function()
				expect(FinishPillRules.active(only())).to.equal(false)
				expect(FinishPillRules.active(only("finishPill"))).to.equal(false)
				expect(FinishPillRules.active(only("finishPill", "finishNow", "buildPin"))).to.equal(
					false
				)
				expect(FinishPillRules.active(only("finishPill", "finishNow", "buildWindow"))).to.equal(
					false
				)
				expect(FinishPillRules.active(only("finishNow", "buildPin", "buildWindow"))).to.equal(
					false
				)
				expect(
					FinishPillRules.active(
						only("finishPill", "finishNow", "buildPin", "buildWindow")
					)
				).to.equal(true)
			end
		)

		it("offers the tier's price by the time left, and nothing under 15 seconds", function()
			local offer = FinishPillRules.offer("room", 5400, {}, priceOf) :: FinishPillRules.Offer
			expect(offer.slot).to.equal("room")
			expect(offer.credit).to.equal(false)
			expect(offer.tier).to.equal(3)
			expect(offer.price).to.equal(35)
			local short = FinishPillRules.offer("station", 60, {}, priceOf) :: FinishPillRules.Offer
			expect(short.tier).to.equal(1)
			expect(short.price).to.equal(5)
			expect(FinishPillRules.offer("station", FinishRules.HIDE_UNDER - 1, {}, priceOf)).to.equal(
				nil
			)
			expect(FinishPillRules.offer("station", 0 / 0, {}, priceOf)).to.equal(nil)
		end)

		it("offers nothing for a tier whose product has no real price", function()
			expect(FinishPillRules.offer("room", 20 * 3600, {}, priceOf)).to.equal(nil) -- tier 5: no product
			for _, bad in { 0, -5, 0 / 0, math.huge } do
				local got = FinishPillRules.offer("room", 60, {}, function(_key: string): number?
					return bad
				end)
				expect(got).to.equal(nil)
			end
		end)

		it("offers a saved finish first when one covers the tier, with no price", function()
			local offer =
				FinishPillRules.offer("room", 5400, { ["3"] = 1 }, priceOf) :: FinishPillRules.Offer
			expect(offer.credit).to.equal(true)
			expect(offer.price).to.equal(nil)
			-- a credit that does not reach this tier leaves the price
			local priced =
				FinishPillRules.offer("room", 5400, { ["1"] = 2 }, priceOf) :: FinishPillRules.Offer
			expect(priced.credit).to.equal(false)
			-- a saved finish also stands where the product has no price
			local saved =
				FinishPillRules.offer("room", 20 * 3600, { ["5"] = 1 }, priceOf) :: FinishPillRules.Offer
			expect(saved.credit).to.equal(true)
		end)

		it("says the price in Robux, or the saved finish and its second press", function()
			local robux = FinishPillRules.offer("room", 5400, {}, priceOf) :: FinishPillRules.Offer
			local top, bottom = FinishPillRules.words(robux, false)
			expect(top).to.equal("Finish now")
			expect(bottom).to.equal("35 Robux")
			expect(FinishPillRules.says(robux, "Cat Hotel", false)).to.equal(
				"Finish the Cat Hotel now for 35 Robux"
			)
			local saved =
				FinishPillRules.offer("room", 5400, { ["3"] = 1 }, priceOf) :: FinishPillRules.Offer
			top, bottom = FinishPillRules.words(saved, false)
			expect(top).to.equal("Finish now")
			expect(bottom).to.equal("Use saved")
			top, bottom = FinishPillRules.words(saved, true)
			expect(top).to.equal("Tap again")
			expect(bottom).to.equal("to use it")
			expect(
				string.find(FinishPillRules.says(saved, "Cat Hotel", true), "Tap again", 1, true)
					~= nil
			).to.equal(true)
		end)

		it(
			"spends a saved finish only on a second press in time; Robux goes straight to Roblox's prompt",
			function()
				local robux =
					FinishPillRules.offer("room", 5400, {}, priceOf) :: FinishPillRules.Offer
				expect(FinishPillRules.spends(robux, nil, 10)).to.equal(true)
				local saved =
					FinishPillRules.offer("room", 5400, { ["3"] = 1 }, priceOf) :: FinishPillRules.Offer
				expect(FinishPillRules.spends(saved, nil, 10)).to.equal(false)
				expect(FinishPillRules.spends(saved, 10, 11)).to.equal(true)
				expect(FinishPillRules.spends(saved, 10, 10 + FinishPillRules.CONFIRM_SECONDS)).to.equal(
					true
				)
				expect(FinishPillRules.spends(saved, 10, 10.1 + FinishPillRules.CONFIRM_SECONDS)).to.equal(
					false
				)
				expect(FinishPillRules.spends(saved, 12, 10)).to.equal(false) -- a clock that went back
			end
		)

		it(
			"places a pill with its button together and starts a new row when one does not fit",
			function()
				local spots, rows = FinishPillRules.place({ 418, 418 }, 668, 8)
				expect(rows).to.equal(2)
				expect(spots[1].row).to.equal(1)
				expect(spots[1].x).to.equal(0)
				expect(spots[2].row).to.equal(2)
				expect(spots[2].x).to.equal(0)
				spots, rows = FinishPillRules.place({ 240, 418 }, 668, 8)
				expect(rows).to.equal(1)
				expect(spots[2].x).to.equal(248)
				spots, rows = FinishPillRules.place({ 240, 418, 240 }, 668, 8)
				expect(rows).to.equal(2)
				expect(spots[3].row).to.equal(2)
				-- a piece wider than the strip still gets a row of its own, and none is none
				spots, rows = FinishPillRules.place({ 900, 100 }, 668, 8)
				expect(rows).to.equal(2)
				expect(spots[1].x).to.equal(0)
				local _, none = FinishPillRules.place({}, 668, 8)
				expect(none).to.equal(0)
			end
		)
	end)
end
