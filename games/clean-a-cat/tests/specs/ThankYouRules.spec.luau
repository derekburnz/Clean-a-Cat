--!strict
return function()
	local ThankYouRules = require(game:GetService("ReplicatedStorage").Shared.ThankYouRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local Products = require(game:GetService("ReplicatedStorage").Shared.Products)
	local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)
	local SaleRules = require(game:GetService("ReplicatedStorage").Shared.SaleRules)

	local DAY = ThankYouRules.DAY_SECONDS
	local NOON = 20000 * DAY + DAY / 2 -- noon UTC on day 20000

	describe("ThankYouRules (thankYouItem, issue 2359)", function()
		it("sits behind a switch that starts off, with its remote and product listed", function()
			expect(table.find(LiveFlags.KEYS, ThankYouRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[ThankYouRules.FLAG]).to.equal(true)
			expect(table.find(Remotes.ClientToServer, "RequestThankYou")).to.be.ok()
			expect(Products.NONE[ThankYouRules.PRODUCT]).to.equal(0)
		end)

		it("costs 25 Robux, 12 on the launch sale", function()
			local regular = SaleRules.REGULAR_PRODUCTS[ThankYouRules.PRODUCT]
			expect(regular).to.equal(25)
			expect(SaleRules.salePriceOf(ThankYouRules.PRODUCT, regular)).to.equal(12)
		end)

		it("reads a missing or broken save field as no buys", function()
			expect(ThankYouRules.hasHeart(nil)).to.equal(false)
			for _, raw in { 5, "x", { count = -1, day = 0 / 0, today = math.huge } } :: { any } do
				local record = ThankYouRules.clean(raw)
				expect(record.count).to.equal(0)
				expect(record.day).to.equal(0)
				expect(record.today).to.equal(0)
				expect(ThankYouRules.hasHeart(raw)).to.equal(false)
			end
		end)

		it("counts every repeat buy, all time and today", function()
			local record: any = nil
			for _ = 1, 3 do
				record = ThankYouRules.add(record, NOON)
			end
			expect(record.count).to.equal(3)
			expect(record.today).to.equal(3)
			expect(record.day).to.equal(20000)
			expect(ThankYouRules.hasHeart(record)).to.equal(true)
		end)

		it("starts today's count again on a new UTC day and keeps the total", function()
			local record = ThankYouRules.add({ count = 7, day = 19999, today = 4 }, NOON)
			expect(record.count).to.equal(8)
			expect(record.today).to.equal(1)
			expect(ThankYouRules.todayCount(record, NOON + DAY)).to.equal(0)
		end)

		it("never changes the record it was given", function()
			local old = { count = 1, day = 20000, today = 1 }
			ThankYouRules.add(old, NOON)
			expect(old.count).to.equal(1)
			expect(old.today).to.equal(1)
		end)

		it("grants a receipt past the daily cap, but opens no prompt past it", function()
			local record = { count = 0, day = 20000, today = ThankYouRules.DAILY_MAX }
			expect(ThankYouRules.mayPrompt(record, NOON, nil, 100)).to.equal(false)
			expect(ThankYouRules.add(record, NOON).today).to.equal(ThankYouRules.DAILY_MAX + 1)
			expect(ThankYouRules.mayPrompt(record, NOON + DAY, nil, 100)).to.equal(true)
		end)

		it("waits between two prompts", function()
			expect(ThankYouRules.mayPrompt(nil, NOON, nil, 100)).to.equal(true)
			expect(ThankYouRules.mayPrompt(nil, NOON, 100, 101)).to.equal(false)
			expect(ThankYouRules.mayPrompt(nil, NOON, 100, 100 + ThankYouRules.PROMPT_SECONDS)).to.equal(
				true
			)
		end)

		it("keeps the cap low and the prompts slow", function()
			expect(ThankYouRules.DAILY_MAX <= 5).to.equal(true)
			expect(ThankYouRules.PROMPT_SECONDS >= 1 / ThankYouRules.REQUEST_PER_SECOND).to.equal(
				true
			)
		end)

		it("puts the gold heart before a buyer's name in chat only", function()
			expect(ThankYouRules.prefix("Sam:", false)).to.equal("Sam:")
			local tagged = ThankYouRules.prefix("Sam:", true)
			expect(tagged:sub(-4)).to.equal("Sam:")
			expect(tagged:find(ThankYouRules.HEART, 1, true)).to.be.ok()
			expect(tagged:find(ThankYouRules.GOLD, 1, true)).to.be.ok()
		end)
	end)
end
