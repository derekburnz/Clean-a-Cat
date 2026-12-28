--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StarterRules = require(Shared:WaitForChild("StarterRules"))
local StarterViewRules = require(Shared:WaitForChild("StarterViewRules"))

return function()
	local prices: { [string]: number } =
		{ GoldenSponge = 99, SecondPetSlot = 249, DoubleCoins = 199 }
	local function price(key: string): unknown
		return prices[key]
	end

	describe("StarterViewRules items and saving", function()
		it("draws the three passes with their own prices", function()
			local items = StarterViewRules.items(price)
			expect(#items).to.equal(#StarterRules.CONTENTS)
			expect(items[1].key).to.equal(StarterRules.CONTENTS[1])
			expect(items[1].price).to.equal(prices[StarterRules.CONTENTS[1]])
		end)

		it(
			"follows the pack's contents: Second Builder in place of the Golden Sponge (issue 1097)",
			function()
				local live: { [string]: number } =
					{ SecondPetSlot = 249, DoubleCoins = 50, SecondBuilder = 299 }
				local items = StarterViewRules.items(function(key: string): unknown
					return live[key]
				end, function(flag: string): boolean
					return flag == StarterRules.BUILDER_FLAG
				end)
				expect(#items).to.equal(3)
				local names: { string } = {}
				for _, item in items do
					table.insert(names, item.key)
					expect(item.key).never.to.equal("GoldenSponge")
				end
				expect(table.find(names, "SecondBuilder")).never.to.equal(nil)
				local total, percent = StarterViewRules.saving(items, 199)
				expect(total).to.equal(598)
				expect(percent).to.equal(65) -- 66.7, down to a multiple of 5 (issue 2863)
			end
		)

		it("draws 3x Coins and the plain worth line with starterTriple (issue 2360)", function()
			local live: { [string]: number } =
				{ SecondPetSlot = 249, TripleCoins = 39, SecondBuilder = 299 }
			local function on(flag: string): boolean
				return flag == StarterRules.TRIPLE_FLAG or flag == StarterRules.BUILDER_FLAG
			end
			local items = StarterViewRules.items(function(key: string): unknown
				return live[key]
			end, on)
			expect(#items).to.equal(3)
			local total = 0
			for _, item in items do
				expect(item.key).never.to.equal("DoubleCoins")
				total += item.price :: number
			end
			-- the worth is the sum of the three passes' own prices, nothing else
			expect(StarterViewRules.saving(items, 199)).to.equal(total)
			expect(total).to.equal(587)
			expect(StarterViewRules.plain(on)).to.equal(true)
			expect(StarterViewRules.plain(nil)).to.equal(false)
			expect(StarterViewRules.worthText(587)).to.equal("Worth 587 Robux on their own")
		end)

		it("works the saving out from the live prices", function()
			local total, percent = StarterViewRules.saving(StarterViewRules.items(price), 299)
			expect(total).to.equal(547)
			expect(percent).to.equal(45)
			expect(StarterViewRules.saveText(45)).to.equal("Bundle · save 45%")
			expect(StarterViewRules.buyText(299)).to.equal("299 Robux · Get pack")
		end)

		it("rounds the saving down at Derek's 199 price (63.6 shows as 60, issue 2863)", function()
			local total, percent = StarterViewRules.saving(StarterViewRules.items(price), 199)
			expect(total).to.equal(547)
			expect(percent).to.equal(60)
		end)

		it("hides the saving when a price is missing or nothing is saved", function()
			local some = StarterViewRules.items(function(key: string): unknown
				return if key == "DoubleCoins" then nil else 100
			end)
			expect(StarterViewRules.saving(some, 50)).to.equal(nil)
			expect(StarterViewRules.saving(StarterViewRules.items(price), nil)).to.equal(nil)
			expect(StarterViewRules.saving(StarterViewRules.items(price), 900)).to.equal(nil)
		end)
	end)

	describe("StarterViewRules clock", function()
		it("keeps the HUD calm: no seconds", function()
			expect(StarterViewRules.hudText(86400 + 20 * 3600 + 14 * 60 + 36)).to.equal("1d 20h")
			expect(StarterViewRules.hudText(5 * 3600 + 12 * 60 + 9)).to.equal("5h 12m")
			expect(StarterViewRules.hudText(12 * 60 + 59)).to.equal("12m")
			expect(StarterViewRules.hudText(20)).to.equal("1m")
		end)

		it("says when the offer ends in the window, never in seconds", function()
			expect(StarterViewRules.windowText(86400 + 20 * 3600 + 14 * 60 + 36)).to.equal(
				"Ends in 1d 20h"
			)
			expect(StarterViewRules.windowText(5 * 3600 + 12 * 60 + 9)).to.equal("Ends in 5h 12m")
			expect(StarterViewRules.windowText(3 * 3600 + 5)).to.equal("Ends in 3h 0m")
			expect(StarterViewRules.left(100, 40)).to.equal(60)
			expect(StarterViewRules.left(100, 400)).to.equal(0)
			expect(StarterViewRules.left(nil, 1)).to.equal(0)
		end)

		it("never skips a second, however late each wait comes back (issue 4747)", function()
			local ends, now = 1000, 924.6
			local was = StarterViewRules.left(ends, now)
			for turn = 1, 75 do
				-- Roblox comes back up to a few frames late
				now += StarterViewRules.untilNext(ends, now) + (turn % 5) * 0.03
				local left = StarterViewRules.left(ends, now)
				expect(was - left).to.equal(1)
				was = left
			end
			expect(was).to.equal(0)
			expect(StarterViewRules.untilNext(ends, 1000)).to.equal(1)
			expect(StarterViewRules.untilNext(nil, 5)).to.equal(1)
			-- starterNoClock (issue 1069): no time left on screen, the same words on the chip and in the window
			expect(StarterViewRules.hudNote(5 * 3600, true)).to.equal("New player offer")
			expect(StarterViewRules.windowNote(5 * 3600, true)).to.equal("New player offer")
			expect(StarterViewRules.hudNote(5 * 3600 + 12 * 60, false)).to.equal("5h 12m")
			expect(StarterViewRules.windowNote(12 * 60, false)).to.equal("Ends in 12m")
		end)

		it(
			"shows the 20 minutes with their seconds, whatever starterNoClock says (issue 4746)",
			function()
				for _, calm in { true, false } do
					expect(StarterViewRules.hudNote(1200, calm, true)).to.equal("20:00")
					expect(StarterViewRules.hudNote(1175, calm, true)).to.equal("19:35")
					expect(StarterViewRules.hudNote(65, calm, true)).to.equal("1:05")
					expect(StarterViewRules.hudNote(0, calm, true)).to.equal("0:00")
					expect(StarterViewRules.windowNote(599, calm, true)).to.equal("Ends in 9:59")
				end
				expect(StarterViewRules.clockText(2 * 3600 + 60)).to.equal("2h 1m")
			end
		)

		it("takes the sparkles, rays and glow away with starterPlain (issue 4190)", function()
			expect(StarterViewRules.PLAIN_FLAG).to.equal("starterPlain")
			expect(StarterViewRules.picture(StarterViewRules.PET_ICON, false)).to.equal(
				StarterViewRules.PET_ICON
			)
			expect(StarterViewRules.picture(StarterViewRules.PET_ICON, true)).to.equal(
				StarterViewRules.PLAIN_ICON
			)
			-- every other picture is itself, the plain one too
			expect(StarterViewRules.picture("ShopBuilder2", true)).to.equal("ShopBuilder2")
			expect(StarterViewRules.picture(StarterViewRules.PLAIN_ICON, true)).to.equal(
				StarterViewRules.PLAIN_ICON
			)
			expect(StarterViewRules.glows(false)).to.equal(true)
			expect(StarterViewRules.glows(true)).to.equal(false)
			-- no shadow bar left under Midas once the glow is gone (issue 4294)
			expect(StarterViewRules.shadowed(false)).to.equal(true)
			expect(StarterViewRules.shadowed(true)).to.equal(false)
			expect(StarterViewRules.rays(StarterViewRules.PET_ICON, false)).to.equal(true)
			expect(StarterViewRules.rays(StarterViewRules.PET_ICON, true)).to.equal(false)
			expect(StarterViewRules.rays("ShopBuilder2", false)).to.equal(false)
		end)

		it("adds Midas as a fourth card with no price, never in the saving (issue 1090)", function()
			local pet = StarterViewRules.petItem()
			expect(pet.name).to.equal("Midas")
			expect(pet.price).to.equal(nil)
			expect(pet.badge).to.equal("Bonus")
			expect(pet.note).to.equal("Pack only")
			expect(StarterViewRules.fine(true)).to.equal(
				"Nothing random. All four are yours to keep."
			)
			expect(StarterViewRules.fine(false)).to.equal(StarterViewRules.FINE)
			local three = StarterViewRules.items(function()
				return 100
			end)
			local total, percent = StarterViewRules.saving(three, 199)
			local four = table.clone(three)
			table.insert(four, pet)
			local total4, percent4 = StarterViewRules.saving(four, 199)
			expect(total).to.equal(300)
			-- a card with no price hides the saving, so the window passes only the three passes to saving
			expect(total4).to.equal(nil)
			expect(percent4).to.equal(nil)
			expect(percent).never.to.equal(nil)
		end)

		it("bobs 3 times on the first visit, once on the next two, then never", function()
			expect(StarterViewRules.bobs(1, false)).to.equal(3)
			expect(StarterViewRules.bobs(2, false)).to.equal(1)
			expect(StarterViewRules.bobs(3, false)).to.equal(1)
			expect(StarterViewRules.bobs(4, false)).to.equal(0)
			expect(StarterViewRules.bobs(1, true)).to.equal(0)
		end)

		it("never hurries", function()
			for _, line in
				{
					StarterViewRules.TITLE,
					StarterViewRules.FINE,
					StarterViewRules.FINE_PET,
					StarterViewRules.petItem().what,
					StarterViewRules.petItem().note or "",
					StarterViewRules.buyText(1),
				}
			do
				local low = string.lower(line)
				for _, word in { "hurry", "limited", "72", "now!", "last chance" } do
					expect(string.find(low, word, 1, true)).to.equal(nil)
				end
			end
		end)
	end)

	describe("StarterViewRules the ad stays on screen (starterStay, issue 1510)", function()
		it("draws a solid piece see-through and leaves a hidden piece hidden", function()
			expect(math.abs(StarterViewRules.ghost(0) - StarterViewRules.GHOST) < 1e-6).to.equal(
				true
			)
			expect(StarterViewRules.ghost(1)).to.equal(1)
			-- a half see-through piece keeps less than half of what it had
			local half = StarterViewRules.ghost(0.5)
			expect(half > 0.5 and half < 1).to.equal(true)
			-- out of range values are read as solid or gone, never past them
			expect(StarterViewRules.ghost(2)).to.equal(1)
			expect(math.abs(StarterViewRules.ghost(-1) - StarterViewRules.GHOST) < 1e-6).to.equal(
				true
			)
		end)

		it("stays readable: the ghost keeps at least a third of each piece", function()
			expect(StarterViewRules.GHOST <= 2 / 3).to.equal(true)
			expect(StarterViewRules.GHOST >= 0.3).to.equal(true)
		end)

		it(
			"goes beside the quest tracker only when the switch is on, it shows and too little fits",
			function()
				expect(StarterViewRules.beside(0.2, 0.6, 180, true)).to.equal(true)
				expect(StarterViewRules.beside(0.2, 0.6, 180, false)).to.equal(false) -- switch off: as before
				expect(StarterViewRules.beside(0.2, 0.6, 0, true)).to.equal(false) -- no tracker: issue 857's hide
				expect(StarterViewRules.beside(0.6, 0.6, 180, true)).to.equal(false) -- it fits under the tracker
				expect(StarterViewRules.beside(1, 0.6, 180, true)).to.equal(false)
				-- (issue 4718) beside it already: a little more room is not enough to go back under, plenty is
				expect(StarterViewRules.beside(0.63, 0.6, 180, true, true)).to.equal(true)
				expect(StarterViewRules.beside(0.63, 0.6, 180, true, false)).to.equal(false)
				expect(StarterViewRules.beside(0.75, 0.6, 180, true, true)).to.equal(false)
				expect(StarterViewRules.beside(0.63, 0.6, 0, true, true)).to.equal(false) -- the tracker went
			end
		)
	end)

	describe("StarterViewRules clear of the counter (starterClear, issue 1166)", function()
		it("boxes a card and its cat", function()
			local box = StarterViewRules.spotBox(
				Vector2.new(700, 120),
				Vector2.new(704, 180),
				Vector2.new(84, 26)
			)
			expect(box.x0).to.equal(658)
			expect(box.x1).to.equal(746)
			expect(box.y0).to.equal(107)
			expect(box.y1).to.equal(193)
		end)

		it("finds a card under the ad, with the margin, and none beside it", function()
			-- Sync's iPhone 13 numbers: the ad at 583-733 x 81-226, place 3's card at 686-770 x 170-196
			local ad = { x0 = 583, y0 = 81, x1 = 733, y1 = 226 }
			local place3 = { x0 = 686, y0 = 170, x1 = 770, y1 = 220 }
			local place1 = { x0 = 475, y0 = 156, x1 = 559, y1 = 200 }
			expect(StarterViewRules.covers(ad, { place1, place3 }, 8)).to.equal(true)
			expect(StarterViewRules.covers(ad, { place1 }, 8)).to.equal(false)
			local near = { x0 = 470, y0 = 100, x1 = 578, y1 = 140 } -- 5 px left of the ad
			expect(StarterViewRules.covers(ad, { near }, 0)).to.equal(false)
			expect(StarterViewRules.covers(ad, { near }, StarterViewRules.CLEAR_MARGIN)).to.equal(
				true
			)
			expect(StarterViewRules.covers(ad, {}, 8)).to.equal(false)
		end)

		it("steps aside at once and comes back only after the hold", function()
			expect(StarterViewRules.aside(true, nil, 10)).to.equal(true)
			expect(StarterViewRules.aside(false, nil, 10)).to.equal(false)
			expect(StarterViewRules.aside(false, 10, 10 + StarterViewRules.CLEAR_HOLD / 2)).to.equal(
				true
			)
			expect(StarterViewRules.aside(false, 10, 10 + StarterViewRules.CLEAR_HOLD)).to.equal(
				false
			)
		end)
	end)

	describe("StarterViewRules.yields", function()
		it(
			"gives way to a counter card only with starterClear on, starterSolid off and not in the top row (issue 1578)",
			function()
				expect(StarterViewRules.yields(true, false, false)).to.equal(true)
				expect(StarterViewRules.yields(false, false, false)).to.equal(false)
				expect(StarterViewRules.yields(true, true, false)).to.equal(false) -- starterSolid: never grey
				expect(StarterViewRules.yields(true, false, true)).to.equal(false) -- hudCompact's top row
				expect(StarterViewRules.yields(false, true, true)).to.equal(false)
			end
		)
	end)

	describe("StarterViewRules.jumpSide", function()
		it(
			"moves the ad left of the jump button only while it reaches into its zone (issue 1321)",
			function()
				expect(StarterViewRules.jumpReach(nil)).to.equal(150)
				expect(StarterViewRules.jumpReach(170)).to.equal(182) -- a measured button needs more than the floor
				expect(StarterViewRules.jumpReach(900)).to.equal(150) -- a reading that cannot be the button is ignored
				-- a 375 px tall screen: the zone starts at y 225
				expect(StarterViewRules.jumpSide(300, 375, 150)).to.equal(
					StarterViewRules.JUMP_SIDE
				)
				expect(StarterViewRules.jumpSide(225, 375, 150)).to.equal(0)
				expect(StarterViewRules.jumpSide(180, 375, 150)).to.equal(0)
			end
		)
	end)

	describe("StarterViewRules.tiled (starterTile, issue 3207)", function()
		it(
			"makes the offer a quick menu button only on a short screen with the quick menu",
			function()
				expect(StarterViewRules.tiled(true, true, true, false)).to.equal(true)
				expect(StarterViewRules.tiled(false, true, true, false)).to.equal(false) -- switch off: as before
				expect(StarterViewRules.tiled(true, false, true, false)).to.equal(false) -- a tablet keeps the side ad
				expect(StarterViewRules.tiled(true, true, false, false)).to.equal(false) -- no quick menu to stand in
				expect(StarterViewRules.tiled(true, true, true, true)).to.equal(false) -- the coin offer has the spot
			end
		)
		it("goes four across only when the Starter button makes a seventh", function()
			expect(StarterViewRules.across(3, 6, true)).to.equal(3)
			expect(StarterViewRules.across(3, 7, true)).to.equal(4)
			expect(StarterViewRules.across(3, 7, false)).to.equal(3)
			expect(StarterViewRules.across(2, 5, true)).to.equal(2)
		end)
	end)
	describe("StarterViewRules starterBuyNow (issue 4139)", function()
		it("is off by default and says what the price button does", function()
			local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
			expect(LiveFlags.OFF_BY_DEFAULT[StarterViewRules.BUY_NOW_FLAG]).to.equal(true)
			expect(StarterViewRules.cardBuySays("Spa Starter Pack", 99)).to.equal(
				"Buy Spa Starter Pack, 99 Robux"
			)
			expect(StarterViewRules.BUY_KIND ~= "starter").to.equal(true)
		end)
	end)

	describe("StarterViewRules saved (starterHero, issue 3803)", function()
		it("gives the parts' worth and the Robux saved from the live prices", function()
			local items = StarterViewRules.items(price)
			local total, robux = StarterViewRules.saved(items, 99)
			expect(total).to.equal(99 + 249 + 199)
			expect(robux).to.equal(99 + 249 + 199 - 99)
			expect(StarterViewRules.savedText(448)).to.equal("Save 448 Robux")
			expect(StarterViewRules.aloneText(547)).to.equal("547 Robux on their own")
		end)

		it("shows nothing when a price is missing or nothing is saved", function()
			local items = StarterViewRules.items(price)
			expect(StarterViewRules.saved(items, nil)).to.equal(nil)
			expect(StarterViewRules.saved(items, 5000)).to.equal(nil)
			local some = StarterViewRules.items(function(key: string): unknown
				return if key == "DoubleCoins" then nil else prices[key]
			end)
			expect(StarterViewRules.saved(some, 99)).to.equal(nil)
		end)
	end)
end
