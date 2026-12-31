--!strict
return function()
	local AskRules = require(game:GetService("ReplicatedStorage").Shared.AskRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local TipsOfferRules = require(game:GetService("ReplicatedStorage").Shared.TipsOfferRules)

	local function due(washes: number, asked: boolean?, settings: unknown): boolean
		return TipsOfferRules.due({ washes = washes, asked = asked == true, settings = settings })
	end

	describe("TipsOfferRules", function()
		it("ships behind a switch that starts off, in the ask queue as tips", function()
			expect(table.find(LiveFlags.KEYS, TipsOfferRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TipsOfferRules.FLAG]).to.equal(true)
			expect(AskRules.known(TipsOfferRules.ASK_ID)).to.equal(true)
		end)

		it("needs every switch it stands on", function()
			for _, off in TipsOfferRules.NEEDS do
				expect(LiveFlags.OFF_BY_DEFAULT[off] ~= nil or table.find(LiveFlags.KEYS, off) ~= nil).to.equal(
					true
				)
				expect(TipsOfferRules.on(function(flag: string): boolean
					return flag ~= off
				end)).to.equal(false)
			end
			expect(TipsOfferRules.on(function(_flag: string): boolean
				return true
			end)).to.equal(true)
		end)

		it("is over once answered or read, not when the next cat took it away at once", function()
			expect(TipsOfferRules.over(true, 0)).to.equal(true)
			expect(TipsOfferRules.over(false, 3.7)).to.equal(false)
			expect(TipsOfferRules.over(false, TipsOfferRules.READ_SECONDS)).to.equal(true)
		end)

		it("is due from the fifth wash, once, and not with tips off already", function()
			expect(due(4)).to.equal(false)
			expect(due(5)).to.equal(true)
			expect(due(500)).to.equal(true)
			expect(due(5, true)).to.equal(false)
			expect(due(5, false, { hints = false })).to.equal(false)
			expect(due(5, false, { hints = true })).to.equal(true)
			expect(due(5, false, {})).to.equal(true)
		end)

		it("takes the highest count a save has, and survives a broken one", function()
			expect(TipsOfferRules.washes(nil, nil, 2)).to.equal(2)
			expect(TipsOfferRules.washes({ all = { washes = 7 } }, { washes = 3 }, 1)).to.equal(7)
			expect(TipsOfferRules.washes({ all = {} }, { washes = 6 }, 1)).to.equal(6)
			expect(TipsOfferRules.washes({ all = 4 }, "x", 0)).to.equal(0)
			expect(TipsOfferRules.washes({ all = { washes = 0 / 0 } }, nil, 1)).to.equal(1)
		end)
	end)
end
