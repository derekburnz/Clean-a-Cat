--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Passes = require(Shared:WaitForChild("Passes"))

local function owning(list: { string }): (key: string) -> boolean
	return function(key: string): boolean
		return table.find(list, key) ~= nil
	end
end

return function()
	describe("Passes", function()
		it("lists the six passes, none created yet", function()
			expect(#Passes.KEYS).to.equal(6)
			for _, key in Passes.KEYS do
				expect(Passes.IDS[key]).to.be.ok()
				expect(Passes.INFO[key]).to.be.ok()
				expect(Passes.id(key)).to.equal(nil) -- 0: hidden until the owner creates it
			end
			expect(Passes.keyOf(0)).to.equal(nil)
			expect(Passes.id("Nope")).to.equal(nil)
		end)

		it(
			"lists the same passes for the dev and the live experience, and none elsewhere",
			function()
				local Products = require(Shared:WaitForChild("Products"))
				for _, byGame in { Passes.IDS_BY_GAME, Products.IDS_BY_GAME } do
					local none = if byGame == Passes.IDS_BY_GAME then Passes.NONE else Products.NONE
					for _, gameId in { Products.DEV_GAME_ID, Products.LIVE_GAME_ID } do
						local set = byGame[gameId]
						expect(set).to.be.ok()
						for key in none do
							expect(type(set[key])).to.equal("number")
						end
						for key in set do
							expect(none[key]).to.equal(0)
						end
					end
					expect(Products.pick(byGame, 0, none)).to.equal(none)
					expect(Products.pick(byGame, Products.DEV_GAME_ID, none)).to.equal(
						byGame[Products.DEV_GAME_ID]
					)
				end
				expect(Products.DEV_GAME_ID ~= Products.LIVE_GAME_ID).to.equal(true)
			end
		)

		it(
			"reads prices with the dev ids only in a local Studio copy, never to sell (issue 1147)",
			function()
				local Products = require(Shared:WaitForChild("Products"))
				for _, byGame in { Passes.IDS_BY_GAME, Products.IDS_BY_GAME } do
					local none = if byGame == Passes.IDS_BY_GAME then Passes.NONE else Products.NONE
					local dev = byGame[Products.DEV_GAME_ID]
					local live = byGame[Products.LIVE_GAME_ID]
					expect(Products.priceSet(byGame, 0, true, none)).to.equal(dev)
					expect(Products.priceSet(byGame, 0, false, none)).to.equal(none)
					expect(Products.priceSet(byGame, 12345, true, none)).to.equal(none)
					expect(Products.priceSet(byGame, Products.DEV_GAME_ID, false, none)).to.equal(
						dev
					)
					expect(Products.priceSet(byGame, Products.LIVE_GAME_ID, true, none)).to.equal(
						live
					)
				end
				-- here (no experience) nothing sells, whatever the price set is
				for _, key in Passes.KEYS do
					expect(Passes.id(key)).to.equal(nil)
				end
				expect(Products.id("StarterPack")).to.equal(nil)
			end
		)

		it("doubles a hand wash with 2x Coins and adds 20% with the Golden Sponge", function()
			expect(Passes.handExtra(20, owning({}))).to.equal(0)
			expect(Passes.handExtra(20, owning({ "DoubleCoins" }))).to.equal(20)
			expect(Passes.handExtra(20, owning({ "GoldenSponge" }))).to.equal(4)
			expect(Passes.handExtra(20, owning({ "DoubleCoins", "GoldenSponge" }))).to.equal(28)
			expect(Passes.handExtra(0, owning({ "DoubleCoins" }))).to.equal(0)
			-- other passes pay nothing
			expect(Passes.handExtra(20, owning({ "Lou", "SecondBuilder", "SecondPetSlot" }))).to.equal(
				0
			)
		end)

		it(
			"adds 200% with the Golden Sponge behind spongeBig, and the passes' shares add (issue 1938)",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(LiveFlags.OFF_BY_DEFAULT[Passes.SPONGE_BIG_FLAG]).to.equal(true)
				-- the sponge alone pays 3 times, with 2x Coins 4 times, with 3x Coins 5 times: never 6 or 9
				expect(Passes.handExtra(20, owning({ "GoldenSponge" }), true)).to.equal(40)
				expect(Passes.handExtra(20, owning({ "DoubleCoins", "GoldenSponge" }), true)).to.equal(
					60
				)
				expect(Passes.handExtra(20, owning({ "TripleCoins", "GoldenSponge" }), true)).to.equal(
					80
				)
				expect(
					Passes.handExtra(
						20,
						owning({ "DoubleCoins", "TripleCoins", "GoldenSponge" }),
						true
					)
				).to.equal(80)
				-- 2x and 3x alone pay what they did
				expect(Passes.handExtra(20, owning({ "DoubleCoins" }), true)).to.equal(20)
				expect(Passes.handExtra(20, owning({ "TripleCoins" }), true)).to.equal(40)
				expect(Passes.handExtra(20, owning({}), true)).to.equal(0)
				expect(Passes.handExtra(0, owning({ "GoldenSponge" }), true)).to.equal(0)
				expect(Passes.handExtra(20, owning({ "Lou", "SecondBuilder" }), true)).to.equal(0)
				-- the switch off: today's numbers
				expect(Passes.handExtra(20, owning({ "GoldenSponge" }), false)).to.equal(4)
				-- the cards say the number the switch gives, and nothing else changes
				local function on(flag: string): boolean
					return flag == Passes.SPONGE_BIG_FLAG
				end
				local function off(_flag: string): boolean
					return false
				end
				local text = Passes.INFO.GoldenSponge.text
				expect(string.find(text, "+20%", 1, true) ~= nil).to.equal(true)
				expect(Passes.spongeText(text, off)).to.equal(text)
				expect(Passes.spongeText(text, nil)).to.equal(text)
				local big = Passes.spongeText(text, on)
				expect(string.find(big, "+200%", 1, true) ~= nil).to.equal(true)
				expect(string.find(big, "+20%% ", 1) == nil).to.equal(true)
				expect(Passes.spongeText("2x coins", on)).to.equal("2x coins")
				-- every place the sponge's number is written follows the switch
				local ShopViewRules =
					require(game:GetService("ReplicatedStorage").Shared.ShopViewRules)
				local StarterViewRules =
					require(game:GetService("ReplicatedStorage").Shared.StarterViewRules)
				local ShortTextRules =
					require(game:GetService("ReplicatedStorage").Shared.ShortTextRules)
				local function price(_key: string): number
					return 99
				end
				for _, card in ShopViewRules.cards(price, owning({}), on) do
					if card.key == "GoldenSponge" then
						expect(string.find(card.text, "+200%", 1, true) ~= nil).to.equal(true)
						expect(ShopViewRules.lineOf(card, on)).to.equal("+200% wash coins")
						expect(ShopViewRules.lineOf(card, off)).to.equal("+20% wash coins")
						expect(ShortTextRules.apply(card.text)).to.equal("+200% on hand washes")
					end
				end
				local info = ShopViewRules.infoOf("GoldenSponge", on) :: any
				expect(info.lines[2]).to.equal("+200% coins on every cat you wash by hand.")
				expect((ShopViewRules.infoOf("GoldenSponge", off) :: any).lines[2]).to.equal(
					"+20% coins on every cat you wash by hand."
				)
				for _, flags in { on, off } do
					for _, item in StarterViewRules.items(price, flags) do
						if item.key == "GoldenSponge" then
							expect(item.what).to.equal(
								if flags == on
									then "Gold bubbles, +200% on hand washes"
									else "Gold bubbles, +20% on hand washes"
							)
						end
					end
				end
			end
		)

		it("triples a hand wash with 3x Coins in place of 2x, never both", function()
			expect(Passes.handExtra(20, owning({ "TripleCoins" }))).to.equal(40)
			expect(Passes.handExtra(20, owning({ "DoubleCoins", "TripleCoins" }))).to.equal(40)
			expect(Passes.handExtra(20, owning({ "TripleCoins", "GoldenSponge" }))).to.equal(52)
			expect(Passes.handLine(owning({ "DoubleCoins", "TripleCoins" }))).to.equal("3x Coins")
			expect(Passes.handLine(owning({ "TripleCoins", "GoldenSponge" }))).to.equal(
				"3x Coins and Golden Sponge"
			)
		end)

		it("offers 3x Coins only once 2x is owned, with coinLadder on", function()
			local function on(flag: string): boolean
				return flag == Passes.LADDER_FLAG
			end
			local function off(_flag: string): boolean
				return false
			end
			expect(Passes.offered("TripleCoins", owning({}), on)).to.equal(false)
			expect(Passes.offered("TripleCoins", owning({ "DoubleCoins" }), on)).to.equal(true)
			expect(Passes.offered("TripleCoins", owning({ "DoubleCoins" }), off)).to.equal(false)
			expect(Passes.offered("TripleCoins", owning({ "TripleCoins" }), off)).to.equal(true) -- shows Owned
			expect(Passes.offered("DoubleCoins", owning({}), off)).to.equal(true)
			-- one rung at a time: 2x goes once 3x is offered
			expect(Passes.offered("DoubleCoins", owning({ "DoubleCoins" }), on)).to.equal(false)
			expect(Passes.offered("DoubleCoins", owning({ "DoubleCoins" }), off)).to.equal(true)
			expect(#Passes.KEYS - 1).to.equal(Passes.SHOP_CARDS)
			expect(Passes.offered("Lou", owning({}), off)).to.equal(true)
		end)

		it(
			"shows 3x Coins greyed beside 2x with coinSideBySide, and the server still refuses it",
			function()
				local function on(flag: string): boolean
					return flag == Passes.LADDER_FLAG or flag == Passes.SIDE_FLAG
				end
				local function ladderOnly(flag: string): boolean
					return flag == Passes.LADDER_FLAG
				end
				-- the card shows and is greyed before 2x is owned
				expect(Passes.shown("TripleCoins", owning({}), on)).to.equal(true)
				expect(Passes.shown("DoubleCoins", owning({}), on)).to.equal(true)
				expect(Passes.locked("TripleCoins", owning({}), on)).to.equal(true)
				-- PassService.onRequest asks Passes.offered: 3x without 2x is refused, side by side or not
				expect(Passes.offered("TripleCoins", owning({}), on)).to.equal(false)
				expect(Passes.offered("TripleCoins", owning({}), ladderOnly)).to.equal(false)
				-- 2x owned: 3x unlocks and is accepted
				expect(Passes.locked("TripleCoins", owning({ "DoubleCoins" }), on)).to.equal(false)
				expect(Passes.offered("TripleCoins", owning({ "DoubleCoins" }), on)).to.equal(true)
				-- 3x owned: it is no longer greyed and 2x steps aside, as 3x pays in its place
				expect(Passes.locked("TripleCoins", owning({ "TripleCoins" }), on)).to.equal(false)
				expect(Passes.shown("DoubleCoins", owning({ "TripleCoins" }), on)).to.equal(false)
				-- without the switch nothing changes: no 3x card before 2x
				expect(Passes.shown("TripleCoins", owning({}), ladderOnly)).to.equal(false)
				expect(Passes.locked("TripleCoins", owning({}), ladderOnly)).to.equal(false)
				-- the switch needs the ladder
				expect(Passes.shown("TripleCoins", owning({}), function(flag: string): boolean
					return flag == Passes.SIDE_FLAG
				end)).to.equal(false)
				expect(Passes.locked("DoubleCoins", owning({}), on)).to.equal(false)
			end
		)

		it("names the recap line from one of its known words", function()
			expect(Passes.handLine(owning({}))).to.equal(nil)
			for _, list in
				{
					{ "DoubleCoins" },
					{ "GoldenSponge" },
					{ "DoubleCoins", "GoldenSponge" },
					{ "TripleCoins" },
					{ "TripleCoins", "GoldenSponge" },
				}
			do
				local line = Passes.handLine(owning(list)) :: string
				expect(table.find(Passes.LINES, line)).to.be.ok()
			end
		end)

		it(
			"covers the helpers' washes with 2x and 3x Coins behind coinsAll (issue 1938)",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(LiveFlags.OFF_BY_DEFAULT[Passes.ALL_FLAG]).to.equal(true)
				-- off: a helper's pay is as it was, whatever is owned
				expect(Passes.helperExtra(30, owning({ "DoubleCoins", "TripleCoins" }), false)).to.equal(
					0
				)
				expect(Passes.helperExtra(30, owning({ "DoubleCoins" }), nil)).to.equal(0)
				-- on: doubled with 2x, tripled with 3x in its place; the sponge and the rest add nothing
				expect(Passes.helperExtra(30, owning({ "DoubleCoins" }), true)).to.equal(30)
				expect(Passes.helperExtra(30, owning({ "TripleCoins" }), true)).to.equal(60)
				expect(Passes.helperExtra(30, owning({ "DoubleCoins", "TripleCoins" }), true)).to.equal(
					60
				)
				expect(Passes.helperExtra(30, owning({ "GoldenSponge", "Lou" }), true)).to.equal(0)
				expect(Passes.helperExtra(0, owning({ "DoubleCoins" }), true)).to.equal(0)
				expect(Passes.helperExtra(0 / 0, owning({ "DoubleCoins" }), true)).to.equal(0)
			end
		)

		it(
			"says every cat on the 2x and 3x cards with coinsAll on, and nothing else changes",
			function()
				local function on(flag: string): boolean
					return flag == Passes.ALL_FLAG
				end
				local function off(_flag: string): boolean
					return false
				end
				for before, after in Passes.ALL_WORDS do
					expect(Passes.coinsText(before, on)).to.equal(after)
					expect(Passes.coinsText(before, off)).to.equal(before)
					expect(Passes.coinsText(before, nil)).to.equal(before)
					expect(string.find(after, "by hand", 1, true)).to.equal(nil)
					expect(string.find(after, "hand washes", 1, true)).to.equal(nil)
				end
				expect(Passes.coinsText(Passes.INFO.DoubleCoins.text, on)).to.equal(
					"Every cat washed in your spa pays double"
				)
				expect(Passes.coinsText(Passes.INFO.GoldenSponge.text, on)).to.equal(
					Passes.INFO.GoldenSponge.text
				)
				-- every card that says it follows the switch, and the short text still drops the line
				local ShopViewRules =
					require(game:GetService("ReplicatedStorage").Shared.ShopViewRules)
				local StarterViewRules =
					require(game:GetService("ReplicatedStorage").Shared.StarterViewRules)
				local ShortTextRules =
					require(game:GetService("ReplicatedStorage").Shared.ShortTextRules)
				local function price(_key: string): number
					return 99
				end
				local seen = 0
				for _, card in ShopViewRules.cards(price, owning({}), on) do
					if card.key == "DoubleCoins" then
						seen += 1
						expect(card.text).to.equal("Double coins on every cat in your spa")
						expect(ShortTextRules.apply(card.text)).to.equal(
							ShortTextRules.apply("Double coins on cats you wash by hand")
						)
					end
				end
				for _, card in ShopViewRules.cards(price, owning({}), off) do
					if card.key == "DoubleCoins" then
						seen += 1
						expect(card.text).to.equal("Double coins on cats you wash by hand")
					end
				end
				expect(seen).to.equal(2)
				for _, item in StarterViewRules.items(price, on) do
					expect(string.find(item.what, "by hand", 1, true)).to.equal(nil)
				end
			end
		)
	end)
end
