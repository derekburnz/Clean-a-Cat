--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatRules = require(Shared:WaitForChild("CatRules"))
local CrateRules = require(Shared:WaitForChild("CrateRules"))
local CrateViewRules = require(Shared:WaitForChild("CrateViewRules"))

return function()
	describe("CrateViewRules.rows", function()
		it("lists every pet in the crate with the chance the roll uses", function()
			for _, kind in CrateRules.KINDS do
				local rows = CrateViewRules.rows(kind, {})
				local odds = CrateRules.odds(kind)
				expect(#rows).to.equal(#odds)
				for index, row in rows do
					expect(row.pet).to.equal(odds[index].pet)
					expect(row.chance).to.equal(CrateViewRules.percentText(odds[index].percent))
				end
				expect(math.abs(CrateViewRules.total(kind) - 100) < 0.001).to.equal(true)
			end
		end)

		it("writes the normal crate's numbers as tuning.md has them", function()
			local rows = CrateViewRules.rows("normal", { Clover = true })
			expect(rows[1].pet).to.equal("Clover")
			expect(rows[1].chance).to.equal("25%")
			expect(rows[1].boost).to.equal("+5%")
			expect(rows[1].owned).to.equal(true)
			expect(rows[2].owned).to.equal(false)
			expect(rows[#rows].rarity).to.equal("Legendary")
			expect(rows[#rows].chance).to.equal("2%")
			expect(rows[#rows].boost).to.equal("+20%")
		end)
	end)

	describe("CrateViewRules.rarityChances", function()
		it("adds the roll's chances up per rarity, Common first, for every crate kind", function()
			for _, kind in CrateRules.KINDS do
				for _, types in { false, true } do
					local sums: { [string]: number } = {}
					for _, entry in CrateRules.odds(kind, types, types) do
						sums[entry.rarity] = (sums[entry.rarity] or 0) + entry.percent
					end
					local total = 0
					local last = 0
					for _, chance in CrateViewRules.rarityChances(kind, types, types) do
						expect(math.abs(chance.percent - sums[chance.rarity]) < 0.001).to.equal(
							true
						)
						expect(chance.percent > 0).to.equal(true)
						expect(chance.text).to.equal(CrateViewRules.percentText(chance.percent))
						local at = table.find(CatRules.RARITIES, chance.rarity) or 0
						expect(at > last).to.equal(true)
						last = at
						total += chance.percent
					end
					expect(math.abs(total - 100) < 0.001).to.equal(true)
				end
			end
		end)

		it("shows the shop crate's five rarities as tuning has them", function()
			local chances = CrateViewRules.rarityChances(CrateRules.SHOP_KIND, false, false)
			expect(#chances).to.equal(5)
			expect(chances[1].rarity).to.equal("Common")
			expect(chances[1].text).to.equal("50%")
			expect(chances[5].rarity).to.equal("Legendary")
			expect(chances[5].text).to.equal("2%")
		end)

		it("leaves out a rarity the crate never gives", function()
			for _, chance in CrateViewRules.rarityChances(CrateRules.GIFT_KIND, false, false) do
				expect(chance.rarity == "Common").to.equal(false)
			end
		end)
	end)

	describe("CrateViewRules luck bar", function()
		it("counts down to the sure Epic and fills as crates open", function()
			expect(CrateViewRules.luckWords({ filled = 0, total = 10, sure = false, text = "" })).to.equal(
				"Epic or better in 10 crates"
			)
			expect(CrateViewRules.luckFill({ filled = 0, total = 10, sure = false, text = "" })).to.equal(
				0
			)
			expect(CrateViewRules.luckFill({ filled = 4, total = 10, sure = false, text = "" })).to.equal(
				0.4
			)
			expect(CrateViewRules.luckWords({ filled = 8, total = 10, sure = false, text = "" })).to.equal(
				"Epic or better in 2 crates"
			)
			expect(CrateViewRules.luckWords({ filled = 9, total = 10, sure = false, text = "" })).to.equal(
				"Epic or better in 1 crate"
			)
		end)

		it("says the next crate is the sure one and shows the bar full", function()
			local sure = { filled = 9, total = 10, sure = true, text = "" }
			expect(CrateViewRules.luckWords(sure)).to.equal("Next crate: Epic or better!")
			expect(CrateViewRules.luckFill(sure)).to.equal(1)
			expect(CrateViewRules.luckWordsShort(sure)).to.equal("Next is Epic!")
			expect(
				CrateViewRules.luckWordsShort({ filled = 6, total = 10, sure = false, text = "" })
			).to.equal("Epic in 4")
		end)
	end)

	describe("CrateViewRules text", function()
		it("writes whole percents plain and others to one place", function()
			expect(CrateViewRules.percentText(25)).to.equal("25%")
			expect(CrateViewRules.percentText(12.5)).to.equal("12.5%")
			expect(CrateViewRules.percentText(6.666)).to.equal("6.7%")
		end)

		it("names the crate and counts what the player holds", function()
			expect(CrateViewRules.title("good")).to.equal("Good crate")
			expect(CrateViewRules.title("normal")).to.equal("Crate")
			expect(CrateViewRules.title(CrateRules.GIFT_KIND)).to.equal("Gift crate")
			expect(CrateViewRules.haveLine("normal", 1)).to.equal("You have 1 crate")
			expect(CrateViewRules.haveLine("normal", 3)).to.equal("You have 3 crates")
			expect(CrateViewRules.haveLine("good", 1)).to.equal("Your day 2 gift")
			expect(CrateViewRules.haveLine("normal", 0)).to.equal("No crates yet")
		end)

		it("collects the kinds the player owns", function()
			local owned = CrateViewRules.ownedKinds({
				{ id = 1, kind = "Angler", star = 1 },
				{ id = 2, kind = "Angler", star = 2, slot = "player" },
			})
			expect(owned.Angler).to.equal(true)
			expect(owned.Clover).to.equal(nil)
		end)
	end)

	describe("CrateViewRules pets window", function()
		local pets: { CrateRules.Pet } = {
			{ id = 1, kind = "Clover", star = 1 },
			{ id = 2, kind = "Clover", star = 1, slot = "player" },
			{ id = 3, kind = "Clover", star = 1 },
			{ id = 4, kind = "Angler", star = 2, slot = "Jo1" },
			{ id = 5, kind = "Blaze", star = 1 },
		}

		it("groups by pet and star, rarest first, slotted ids first", function()
			local groups = CrateViewRules.groups(pets)
			expect(#groups).to.equal(3)
			expect(groups[1].kind).to.equal("Blaze")
			expect(groups[2].kind).to.equal("Angler")
			local cozy = groups[3]
			expect(cozy.count).to.equal(3)
			expect(cozy.ids[1]).to.equal(2)
			expect(#cozy.free).to.equal(2)
			expect(cozy.canFuse).to.equal(true)
			expect(groups[1].canFuse).to.equal(false)
			local ids = CrateViewRules.fuseIds(cozy) :: { number }
			expect(#ids).to.equal(3)
			expect(ids[1]).to.equal(2)
			expect(CrateViewRules.fuseIds(groups[2])).to.equal(nil)
		end)

		it(
			"keeps pets that are away out of a tile's fuse and puts them last (issue 3861)",
			function()
				local four: { CrateRules.Pet } = {
					{ id = 1, kind = "Clover", star = 1 },
					{ id = 2, kind = "Clover", star = 1 },
					{ id = 3, kind = "Clover", star = 1 },
					{ id = 4, kind = "Clover", star = 1 },
				}
				local group = CrateViewRules.groups(four, { [1] = true })[1]
				expect(group.count).to.equal(4)
				expect(group.canFuse).to.equal(true)
				expect(group.free[1]).to.equal(2)
				expect(group.ids[4]).to.equal(1)
				local tiles = CrateViewRules.tiles(four, true, { [1] = true })
				expect(#tiles).to.equal(4)
				for _, id in CrateViewRules.fuseIds(tiles[1]) :: { number } do
					expect(id).never.to.equal(1)
				end
				-- two away: only two are home, so no Fuse
				expect(CrateViewRules.groups(four, { [1] = true, [2] = true })[1].canFuse).to.equal(
					false
				)
			end
		)

		it("lists you, then the helpers, locking those not hired", function()
			local rows = CrateViewRules.slotRows(pets, { Jo = true })
			expect(#rows).to.equal(4)
			expect(rows[1].who).to.equal("You")
			expect(rows[1].say).to.equal("Clover: tips +5%")
			expect(rows[2].who).to.equal("Jo")
			expect(rows[2].say).to.equal("Angler, 2 stars: pay +18%")
			expect(rows[3].locked).to.equal(true)
			expect(rows[3].say).to.equal("Comes when Sam is hired")
		end)

		it("gives each row a second slot with the Second pet slot pass", function()
			local two: { CrateRules.Pet } = {
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Angler", star = 2, slot = "player2" },
				{ id = 3, kind = "Blaze", star = 1, slot = "Jo2" },
			}
			local rows = CrateViewRules.slotRows(two, { Jo = true }, true)
			expect(rows[1].slot2).to.equal("player2")
			expect((rows[1].pet2 :: CrateRules.Pet).id).to.equal(2)
			expect(rows[1].say).to.equal("Clover +5%, Angler +18%")
			expect(rows[2].slot2).to.equal("Jo2")
			expect(rows[2].say).to.equal("Blaze +20%")
			expect(rows[3].say).to.equal("Comes when Sam is hired")
			expect(rows[3].pet2).to.equal(nil)
			local one = CrateViewRules.slotRows(two, { Jo = true })
			expect(one[1].slot2).to.equal(nil)
			expect(one[1].pet2).to.equal(nil)
		end)

		it("takes a pet off its slot on a second tap, else puts a free one in", function()
			local groups = CrateViewRules.groups(pets)
			local cozy = groups[3]
			local id, slot = CrateViewRules.placeFor(cozy, "player", pets)
			expect(id).to.equal(2)
			expect(slot).to.equal(nil)
			id, slot = CrateViewRules.placeFor(cozy, "Jo1", pets)
			expect(id).to.equal(1)
			expect(slot).to.equal("Jo1")
		end)

		it(
			"with petSingles draws one tile per pet, one Fuse per three, no stars at one star",
			function()
				local tiles = CrateViewRules.tiles(pets, true)
				expect(#tiles).to.equal(5)
				local clovers: { CrateViewRules.Group } = {}
				for _, tile in tiles do
					expect(tile.count).to.equal(1)
					if tile.kind == "Clover" then
						table.insert(clovers, tile)
					end
				end
				expect(#clovers).to.equal(3)
				expect(clovers[1].own).to.equal(2)
				expect(clovers[1].canFuse).to.equal(true)
				expect(clovers[2].canFuse).to.equal(false)
				expect(clovers[3].canFuse).to.equal(false)
				local ids = CrateViewRules.fuseIds(clovers[1]) :: { number }
				expect(#ids).to.equal(3)
				expect(ids[1]).to.equal(2)
				-- a tap is about that one pet
				local id, slot = CrateViewRules.placeFor(clovers[1], "player", pets)
				expect(id).to.equal(2)
				expect(slot).to.equal(nil)
				id, slot = CrateViewRules.placeFor(clovers[2], "player", pets)
				expect(id).to.equal(clovers[2].own)
				expect(slot).to.equal("player")
				expect(#CrateViewRules.tiles(pets, false)).to.equal(3)
				expect(CrateViewRules.showStars(1, true)).to.equal(false)
				expect(CrateViewRules.showStars(2, true)).to.equal(true)
				expect(CrateViewRules.showStars(1, false)).to.equal(true)
			end
		)
	end)
	describe("CrateViewRules.shopRows", function()
		local prices: { [string]: number } = { CrateOne = 49, CrateFive = 199 }
		local function price(key: string): unknown
			return prices[key]
		end

		it("lists the Robux rows in the shop's order with their real prices", function()
			local rows = CrateViewRules.shopRows("normal", true, price)
			expect(#rows).to.equal(2)
			expect(rows[1].key).to.equal("CrateOne")
			expect(rows[1].label).to.equal("1 crate")
			expect(rows[1].price).to.equal(49)
			expect(rows[2].label).to.equal("5 crates")
			expect(rows[2].price).to.equal(199)
		end)

		it("shows nothing when the player may not buy, or on the good crate", function()
			expect(#CrateViewRules.shopRows("normal", false, price)).to.equal(0)
			expect(#CrateViewRules.shopRows("good", true, price)).to.equal(0)
		end)

		it("leaves out a row whose price is missing or not real", function()
			local rows = CrateViewRules.shopRows("normal", true, function(key: string): unknown
				return if key == "CrateFive" then 199 elseif key == "CrateOne" then 0 / 0 else nil
			end)
			expect(#rows).to.equal(1)
			expect(rows[1].key).to.equal("CrateFive")
			expect(#CrateViewRules.shopRows("normal", true, function(): unknown
				return -5
			end)).to.equal(0)
		end)

		it("says how many crates a row gives, for its picture (crateBuyRow)", function()
			local rows = CrateViewRules.shopRows("normal", true, price)
			expect(rows[1].crates).to.equal(1)
			expect(rows[2].crates).to.equal(5)
		end)
	end)

	describe("CrateViewRules.sellsHere (crateNoBuy, issue 5338)", function()
		local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
		local attribute = LiveFlags.ATTRIBUTE_PREFIX .. CrateViewRules.NO_BUY_FLAG

		it("sells crates everywhere with the switch off, only from the Shop with it on", function()
			local was = ReplicatedStorage:GetAttribute(attribute)
			ReplicatedStorage:SetAttribute(attribute, false)
			expect(CrateViewRules.sellsHere(false)).to.equal(true)
			ReplicatedStorage:SetAttribute(attribute, true)
			expect(CrateViewRules.sellsHere(false)).to.equal(false)
			expect(CrateViewRules.sellsHere(true)).to.equal(true)
			ReplicatedStorage:SetAttribute(attribute, was)
		end)
	end)

	describe("CrateViewRules.petsRow (crateBuyRow, issue 1801)", function()
		it("ships behind its switch, off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(LiveFlags.OFF_BY_DEFAULT[CrateViewRules.BUY_FLAG]).to.equal(true)
		end)

		it("shows a held crate with crateMenu, as before", function()
			local kind, count = CrateViewRules.petsRow(true, "good", 2, false)
			expect(kind).to.equal("good")
			expect(count).to.equal(2)
			kind, count = CrateViewRules.petsRow(true, "good", 2, true)
			expect(kind).to.equal("good")
			expect(count).to.equal(2)
		end)

		it("shows the normal crate with none held only while the player may buy", function()
			local kind, count = CrateViewRules.petsRow(true, nil, 0, true)
			expect(kind).to.equal("normal")
			expect(count).to.equal(0)
			kind, count = CrateViewRules.petsRow(false, nil, 0, true)
			expect(kind).to.equal("normal")
			expect(count).to.equal(0)
			expect((CrateViewRules.petsRow(true, nil, 0, false))).to.equal(nil)
			expect((CrateViewRules.petsRow(false, nil, 0, false))).to.equal(nil)
		end)

		it("shows no row for a crate that stands in the spa (crateMenu off)", function()
			expect((CrateViewRules.petsRow(false, "normal", 1, false))).to.equal(nil)
			expect((CrateViewRules.petsRow(false, "normal", 1, true))).to.equal(nil)
		end)

		it("words the row for none, one and many", function()
			expect(CrateViewRules.cratesLine(0)).to.equal("No crates yet")
			expect(CrateViewRules.cratesLine(1)).to.equal("1 crate to open")
			expect(CrateViewRules.cratesLine(3)).to.equal("3 crates to open")
		end)

		describe("CrateViewRules.effectText", function()
			it("says what a pet gives with petLines, with its true boost", function()
				local function on(flag: string): boolean
					return flag == CrateViewRules.LINES_FLAG
				end
				expect(CrateViewRules.boostText("Clover", 1)).to.equal("+5%")
				expect(CrateViewRules.boostText("Angler", 2)).to.equal("+18%")
				expect(CrateViewRules.boostText("Blaze", 3)).to.equal("+40%")
				expect(CrateViewRules.effectText(0.05, on)).to.equal("+5% tips or pay")
				expect(CrateViewRules.effectText(0.05)).to.equal("+5% boost")
				-- a helper's pets raise their pay by at most PET_CAP, so a boost over it says both true numbers
				expect(CrateViewRules.effectText(CrateRules.boost("Blaze", 3), on)).to.equal(
					"+40% tips, +30% pay"
				)
				expect(CrateViewRules.effectText(CrateRules.boost("Blaze", 2), on)).to.equal(
					"+30% tips or pay"
				)
				expect(CrateViewRules.effectText(CrateRules.boost("Blaze", 3))).to.equal(
					"+40% boost"
				)
			end)
		end)
	end)
	describe("CrateViewRules petBreakdown (issue 1249)", function()
		it("says what a pet does with you and with a helper, the helper cap applied", function()
			local mine, theirs = CrateViewRules.tileLines(0.4)
			expect(mine).to.equal("+40% tip money")
			expect(theirs).to.equal("+30% helper coins")
			mine, theirs = CrateViewRules.tileLines(0.05)
			expect(mine).to.equal("+5% tip money")
			expect(theirs).to.equal("+5% helper coins")
		end)

		it("says the same two lines in fewer words for a narrow tile (issue 1461)", function()
			local mine, theirs = CrateViewRules.tileLinesShort(0.4)
			expect(mine).to.equal("+40% tips")
			expect(theirs).to.equal("+30% helper")
			mine, theirs = CrateViewRules.tileLinesShort(0.05)
			expect(mine).to.equal("+5% tips")
			expect(theirs).to.equal("+5% helper")
		end)

		it("never leaves a chance list boost as a bare number (issue 1500)", function()
			expect(CrateViewRules.effectShort(0.05)).to.equal("+5% tips")
			expect(CrateViewRules.effectShort(0.2)).to.equal("+20% tips")
			expect(CrateViewRules.ODDS_READ_FLAG).to.equal("petOddsRead")
			expect(CrateViewRules.ODDS_PIC_FIT < 0.92).to.equal(true)
		end)

		it("says each slot's pet in words and adds up what the pets give now", function()
			local pets: { CrateRules.Pet } = {
				{ id = 1, kind = "Clover", star = 1, slot = "player" },
				{ id = 2, kind = "Angler", star = 2, slot = "Jo1" },
			}
			local rows = CrateViewRules.slotRows(pets, { Jo = true, Sam = true }, false, true)
			expect(rows[1].say).to.equal("Clover: +5% tip money")
			expect(rows[2].say).to.equal("Angler, 2 stars: +18% coins a wash")
			expect(rows[3].say).to.equal("Empty: tap, then a pet")
			expect(CrateViewRules.totals(pets, { Jo = true }, false, { Jo = "Captain Bubbles" })).to.equal(
				"Now: +5% tip money for you · +18% coins from Captain Bubbles"
			)
			expect(CrateViewRules.totals({}, {}, false)).to.equal(
				"Put a pet beside you or a helper to get a boost"
			)
		end)
	end)

	describe("CrateViewRules perk words (petPerks, issue 1503)", function()
		local function on(flag: string): boolean
			return flag == "petPerks"
		end
		local function off(_flag: string): boolean
			return false
		end

		it("says a pet's other perks in one line, or nothing", function()
			expect(CrateViewRules.alsoLine("Blaze", 1, on)).to.equal(
				"+10% rare cats, +10% faster helpers"
			)
			expect(CrateViewRules.alsoLine("Clover", 1, on)).to.equal(nil)
			expect(CrateViewRules.alsoLine("Blaze", 1, off)).to.equal(nil)
		end)

		it("says them in the fewest words, one a line, for a tile", function()
			local lines = CrateViewRules.alsoShort("Dragon", 1, on)
			expect(#lines).to.equal(2)
			expect(lines[1]).to.equal("+5% rare")
			expect(lines[2]).to.equal("+5% helpers")
			expect(#CrateViewRules.alsoShort("Dragon", 1, off)).to.equal(0)
		end)

		it("counts them on a narrow row and lists them all for the notice", function()
			expect(CrateViewRules.moreText(0.2, 2)).to.equal("+20% tips, 2 more")
			expect(CrateViewRules.perkNotice("Blaze", 1, on)).to.equal(
				"Blaze: +20% tips, +10% rare cats, +10% faster helpers"
			)
		end)

		it("adds them to the player's slot row only", function()
			local pet: CrateRules.Pet = { id = 1, kind = "Angler", star = 1, slot = "player" }
			expect(CrateViewRules.petLine(pet :: any, "player", true, on)).to.equal(
				"Angler: +12% tip money, +5% rare cats"
			)
			expect(CrateViewRules.petLine(pet :: any, "Jo1", true, on)).to.equal(
				"Angler: +12% coins a wash"
			)
		end)
	end)
	describe("CrateViewRules.slotBits", function()
		local function isOn(_flag: string): boolean
			return true
		end

		it("gives nothing for an empty row", function()
			expect(#CrateViewRules.slotBits("player", nil, nil, isOn)).to.equal(0)
		end)

		it("starts with the coin and the pet's own boost beside the player", function()
			local pet: CrateRules.Pet = { id = 1, kind = "Clover", star = 1, slot = "player" }
			local bits = CrateViewRules.slotBits("player", pet, nil, isOn)
			expect(bits[1].icon).to.equal("Coins")
			expect(bits[1].text).to.equal(
				`+{math.floor(CrateRules.boost("Clover", 1) * 100 + 0.5)}%`
			)
		end)

		it("stops a helper's coins at the pet cap and shows no other perk", function()
			local pet: CrateRules.Pet = { id = 1, kind = "Blaze", star = 3, slot = "Jo1" }
			local twin: CrateRules.Pet = { id = 2, kind = "Blaze", star = 3, slot = "Jo2" }
			local bits = CrateViewRules.slotBits("Jo1", pet, twin, isOn)
			expect(#bits).to.equal(1)
			expect(bits[1].text).to.equal(`+{math.floor(CrateRules.petCap() * 100 + 0.5)}%`)
		end)

		it("gives every bit a picture and a number", function()
			for _, row in CrateRules.odds("normal") do
				local pet: CrateRules.Pet = { id = 1, kind = row.pet, star = 2, slot = "player" }
				for _, bit in CrateViewRules.slotBits("player", pet, nil, isOn) do
					expect(type(bit.icon)).to.equal("string")
					expect(string.sub(bit.text, 1, 1)).to.equal("+")
				end
			end
		end)
	end)
	describe("CrateViewRules.luckMarks (crateLuck, issue 2056)", function()
		it(
			"draws nothing with the switch off, for a crate with no counter, or before the count is known",
			function()
				expect(CrateViewRules.luckMarks("normal", 4, false, true)).to.equal(nil)
				expect(CrateViewRules.luckMarks("star", 4, true, true)).to.equal(nil)
				expect(CrateViewRules.luckMarks("normal", nil, true, true)).to.equal(nil)
				expect(CrateViewRules.luckMarks("normal", 4, true, false)).to.equal(nil)
			end
		)

		it("lights one paw per crate opened since the last Epic and says the count", function()
			local total = CrateRules.LUCK_COUNT
			local fresh =
				CrateViewRules.luckMarks("normal", total, true, true) :: CrateViewRules.LuckMarks
			expect(fresh.filled).to.equal(0)
			expect(fresh.total).to.equal(total)
			expect(fresh.sure).to.equal(false)
			expect(fresh.text).to.equal(`0 / {total}`)
			local mid =
				CrateViewRules.luckMarks("normal", 4, true, true) :: CrateViewRules.LuckMarks
			expect(mid.filled).to.equal(total - 4)
			expect(mid.text).to.equal(`{total - 4} / {total}`)
			local last =
				CrateViewRules.luckMarks("normal", 1, true, true) :: CrateViewRules.LuckMarks
			expect(last.filled).to.equal(total - 1)
			expect(last.sure).to.equal(true)
			expect(last.text).to.equal("Next is Epic!")
		end)

		it("keeps a strange count inside the row", function()
			local over =
				CrateViewRules.luckMarks("normal", 99, true, true) :: CrateViewRules.LuckMarks
			expect(over.filled).to.equal(0)
			local under =
				CrateViewRules.luckMarks("normal", -3, true, true) :: CrateViewRules.LuckMarks
			expect(under.sure).to.equal(true)
		end)
	end)
end
