--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CatPassRules = require(Shared:WaitForChild("CatPassRules"))
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local ShopViewRules = require(Shared:WaitForChild("ShopViewRules"))
local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

return function()
	local function card(key: string, owned: boolean?, was: number?): ShopViewRules.Card
		return {
			key = key,
			name = key,
			text = "",
			icon = "Star",
			badge = nil,
			price = 99,
			owned = owned == true,
			was = was,
		}
	end
	local function only(flags: { [string]: boolean }): (string) -> boolean
		return function(flag: string): boolean
			return flags[flag] == true
		end
	end
	local function keys(entries: { StoreTabRules.Entry }): { string }
		local out: { string } = {}
		for _, entry in entries do
			table.insert(out, entry.key)
		end
		return out
	end
	local passes = {
		card("DoubleCoins"),
		card("SecondBuilder"),
		card("GoldenSponge", false, 198),
		card("Lou", true),
		card("SecondPetSlot"),
	}

	describe("StoreTabRules (issue 1769, switch storeTabs)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, StoreTabRules.FLAG) ~= nil).to.equal(true)
		end)

		it("opens on Featured and shows CatPass and Codes only with their switches", function()
			local plain = StoreTabRules.tabs(only({}))
			expect(plain[1].id).to.equal("Featured")
			expect(#plain).to.equal(4)
			local all = StoreTabRules.tabs(only({ catPass = true, codes = true }))
			expect(#all).to.equal(6)
			expect(StoreTabRules.clean("CatPass", only({}))).to.equal("Featured")
			expect(StoreTabRules.clean("CatPass", only({ catPass = true }))).to.equal("CatPass")
			expect(StoreTabRules.clean(nil, only({}))).to.equal("Featured")
			for _, tab in StoreTabRules.TABS do
				expect(tab.icon ~= "").to.equal(true)
			end
		end)

		it("puts the pack first, then the sale, then the two best passes on Featured", function()
			local input: StoreTabRules.Input = {
				passes = passes,
				crates = {},
				starter = { price = 199, name = "Spa Starter Pack" },
				catPass = false,
			}
			local entries = StoreTabRules.entries("Featured", input)
			expect(entries[1].kind).to.equal("starter")
			expect(entries[1].wide).to.equal(true)
			local got = keys(entries)
			expect(got[2]).to.equal("GoldenSponge")
			expect(got[3]).to.equal("DoubleCoins")
			expect(got[4]).to.equal("SecondBuilder")
			expect(#got).to.equal(4)
			-- with no pack the sale card leads
			input.starter = nil
			expect(StoreTabRules.entries("Featured", input)[1].key).to.equal("GoldenSponge")
		end)

		it("splits the boosts from the passes and puts owned passes last", function()
			local input: StoreTabRules.Input =
				{ passes = passes, crates = {}, starter = nil, catPass = false }
			local boosts = keys(StoreTabRules.entries("Boosts", input))
			expect(#boosts).to.equal(1)
			expect(boosts[1]).to.equal("DoubleCoins")
			local rest = StoreTabRules.entries("Passes", input)
			expect(#rest).to.equal(4)
			expect(rest[#rest].key).to.equal("Lou")
			expect(rest[#rest].owned).to.equal(true)
		end)

		it("makes crate cards open the chances and shows the CatPass card only when on", function()
			local input: StoreTabRules.Input = {
				passes = {},
				crates = { { key = "CrateOne", label = "1 crate", price = 49, crates = 1 } },
				starter = nil,
				catPass = false,
			}
			local crates = StoreTabRules.entries("Crates", input)
			expect(#crates).to.equal(1)
			expect(crates[1].kind).to.equal("crate")
			expect(crates[1].price).to.equal(49)
			expect(#StoreTabRules.entries("CatPass", input)).to.equal(0)
			input.catPass = true
			expect(StoreTabRules.entries("CatPass", input)[1].kind).to.equal("catpass")
			expect(StoreTabRules.entries("CatPass", input)[1].price).to.equal(nil)
			input.catPassPrice = 399 -- issue 2738: the CatPass tab's button shows Roblox's price
			expect(StoreTabRules.entries("CatPass", input)[1].price).to.equal(399)
		end)

		it("lays a wide card alone on its row", function()
			local input: StoreTabRules.Input = {
				passes = passes,
				crates = {},
				starter = { price = nil, name = "Pack" },
				catPass = false,
			}
			local rows = StoreTabRules.rows(StoreTabRules.entries("Featured", input), 2)
			expect(#rows[1]).to.equal(1)
			expect(#rows[2]).to.equal(2)
			expect(#rows[3]).to.equal(1)
			expect(StoreTabRules.perRow(true)).to.equal(2)
			expect(StoreTabRules.perRow(false)).to.equal(3)
		end)
	end)

	describe("StoreTabRules shopTrim (issue 3580)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.TRIM_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, StoreTabRules.TRIM_FLAG) ~= nil).to.equal(true)
		end)

		it("drops the Boosts and Crates tabs and sends Boosts to Passes", function()
			local trim = only({ shopTrim = true, catPass = true, codes = true })
			local ids: { string } = {}
			for _, tab in StoreTabRules.tabs(trim) do
				table.insert(ids, tab.id)
			end
			expect(table.find(ids, "Boosts")).to.equal(nil)
			expect(table.find(ids, "Crates")).to.equal(nil)
			expect(table.find(ids, "Passes") ~= nil).to.equal(true)
			expect(StoreTabRules.clean("Boosts", trim)).to.equal("Passes")
			expect(StoreTabRules.clean("Crates", trim)).to.equal("Featured")
			expect(StoreTabRules.clean("Boosts", only({}))).to.equal("Boosts")
		end)

		it("lists the coin boosts on Passes", function()
			local input: StoreTabRules.Input = {
				passes = passes,
				crates = {},
				starter = nil,
				catPass = false,
				boostsInPasses = true,
			}
			local got = StoreTabRules.entries("Passes", input)
			expect(#got).to.equal(5)
			expect(table.find(keys(got), "DoubleCoins") ~= nil).to.equal(true)
			expect(got[#got].key).to.equal("Lou")
		end)
	end)

	describe("StoreTabRules passTabRests (issue 4804)", function()
		local seasons = CatPassRules.SEASONS
		local before = seasons[1].startsAt - 1
		local during = seasons[1].startsAt
		local last = seasons[#seasons].endsAt - 1
		local after = seasons[#seasons].endsAt
		local rests = only({ catPass = true, codes = true, passTabRests = true })
		local stays = only({ catPass = true, codes = true })

		-- the CatPass tab and the CatPass cards of a Shop drawn at `now`, as ShopController and ShopWindow draw it
		local function shown(isOn: (string) -> boolean, now: number): (boolean, number)
			local catPass = StoreTabRules.passShown(isOn, now)
			local input: StoreTabRules.Input = {
				passes = passes,
				crates = {},
				starter = nil,
				catPass = catPass,
			}
			local tab, cards = false, 0
			for _, entry in StoreTabRules.tabs(isOn, catPass) do
				tab = tab or entry.id == "CatPass"
			end
			local drawn: { StoreTabRules.Entry } = StoreTabRules.featuredLook(input)
			for _, entry in StoreTabRules.entries("CatPass", input) do
				table.insert(drawn, entry)
			end
			for _, entry in drawn do
				cards += if entry.kind == "catpass" then 1 else 0
			end
			return tab, cards
		end

		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.REST_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, StoreTabRules.REST_FLAG) ~= nil).to.equal(true)
		end)

		it("leaves out the tab and the card when no season runs", function()
			for _, now in { before, after } do
				local tab, cards = shown(rests, now)
				expect(tab).to.equal(false)
				expect(cards).to.equal(0)
			end
		end)

		it("shows both from a season's first second to its last", function()
			for _, now in { during, last } do
				local tab, cards = shown(rests, now)
				expect(tab).to.equal(true)
				expect(cards).to.equal(2)
			end
		end)

		it("keeps both all year with the switch off", function()
			for _, now in { before, during, last, after } do
				local tab, cards = shown(stays, now)
				expect(tab).to.equal(true)
				expect(cards).to.equal(2)
			end
			expect(#StoreTabRules.tabs(stays, false)).to.equal(#StoreTabRules.tabs(stays))
		end)

		it("needs catPass on, season or not", function()
			expect(StoreTabRules.passShown(only({ passTabRests = true }), during)).to.equal(false)
			expect(StoreTabRules.passShown(only({}), during)).to.equal(false)
		end)

		it("sends the open CatPass tab to Featured when the season ends", function()
			expect(StoreTabRules.clean("CatPass", rests, true)).to.equal("CatPass")
			expect(StoreTabRules.clean("CatPass", rests, false)).to.equal("Featured")
			expect(StoreTabRules.clean("Passes", rests, false)).to.equal("Passes")
			expect(StoreTabRules.clean("CatPass", stays, false)).to.equal("CatPass")
		end)
	end)

	describe("StoreTabRules passGrid (issue 3387)", function()
		local function entry(key: string, wide: boolean): any
			return {
				kind = "pass",
				key = key,
				name = key,
				icon = "",
				price = 1,
				owned = false,
				wide = wide,
			}
		end
		it("never leaves a lone or short row", function()
			local list = { entry("W", true) }
			for index = 1, 5 do
				table.insert(list, entry("P" .. index, false))
			end
			local rows = StoreTabRules.tidyRows(list, 3)
			expect(#rows).to.equal(3)
			expect(#rows[1]).to.equal(1)
			expect(#rows[2]).to.equal(3)
			expect(#rows[3]).to.equal(2)
			local seven = {}
			for index = 1, 7 do
				table.insert(seven, entry("P" .. index, false))
			end
			local split = StoreTabRules.tidyRows(seven, 3)
			expect(#split[1] + #split[2] + #split[3]).to.equal(7)
			expect(#split[3]).to.equal(2)
			local four = StoreTabRules.tidyRows(
				{ entry("a", false), entry("b", false), entry("c", false), entry("d", false) },
				3
			)
			expect(#four[1]).to.equal(2)
			expect(#four[2]).to.equal(2)
		end)
	end)

	describe("StoreTabRules starterInPasses (issue 4138)", function()
		local every = { price = 399, each = 945, save = "Save 546 (58%)", owned = false }
		local function input(on: boolean, starter: any, card: any): StoreTabRules.Input
			return {
				passes = passes,
				crates = {},
				starter = starter,
				catPass = false,
				everyPass = card,
				tidyGrid = true,
				boostsInPasses = true,
				starterInPasses = on,
			}
		end
		local pack = { price = 99, name = "Spa Starter Pack" }

		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.STARTER_PASSES_FLAG]).to.equal(true)
		end)

		it(
			"puts the pack first on Passes only with the switch and only while it is offered",
			function()
				local off = StoreTabRules.entries("Passes", input(false, pack, every))
				expect(off[1].kind).to.equal("everypass")
				expect(off[1].top).to.equal(nil)
				local on = StoreTabRules.entries("Passes", input(true, pack, every))
				expect(on[1].kind).to.equal("starter")
				expect(on[1].price).to.equal(99)
				expect(on[2].kind).to.equal("everypass")
				expect(#on).to.equal(#off + 1)
				-- bought or ended: ShopController gives no starter, and the tab is as before
				local gone = StoreTabRules.entries("Passes", input(true, nil, every))
				expect(#gone).to.equal(#off)
				expect(gone[1].kind).to.equal("everypass")
				expect(gone[1].top).to.equal(nil)
				-- Featured keeps its own card either way
				expect(StoreTabRules.featuredLook(input(true, pack, every))[1].kind).to.equal(
					"starter"
				)
				expect(StoreTabRules.featuredLook(input(false, pack, every))[1].kind).to.equal(
					"starter"
				)
			end
		)

		it("shares the top row with Every Pass, two cards side by side", function()
			local on = StoreTabRules.entries("Passes", input(true, pack, every))
			for _, perRow in { 2, 3 } do
				local both: { { { StoreTabRules.Entry } } } =
					{ StoreTabRules.tidyRows(on, perRow), StoreTabRules.rows(on, perRow) }
				for _, rows in both do
					expect(#rows[1]).to.equal(2)
					expect(rows[1][1].kind).to.equal("starter")
					expect(rows[1][2].kind).to.equal("everypass")
					expect(rows[2][1].kind).to.equal("pass")
				end
			end
		end)

		it("has the row to itself with no Every Pass card or an owned one", function()
			local alone = StoreTabRules.entries("Passes", input(true, pack, nil))
			local rows = StoreTabRules.tidyRows(alone, 3)
			expect(#rows[1]).to.equal(1)
			expect(rows[1][1].kind).to.equal("starter")
			local owned =
				StoreTabRules.entries("Passes", input(true, pack, { price = 399, owned = true }))
			expect(owned[1].kind).to.equal("starter")
			expect(owned[2].kind).to.equal("pass") -- an owned Every Pass is with the owned cards, at the end
			expect(#StoreTabRules.tidyRows(owned, 3)[1]).to.equal(1)
		end)

		it("leaves wide cards without the mark on their own rows", function()
			local function wide(key: string, top: boolean?): any
				return {
					kind = "pass",
					key = key,
					name = key,
					icon = "",
					owned = false,
					wide = true,
					top = top,
				}
			end
			expect(#StoreTabRules.tidyRows({ wide("a"), wide("b") }, 3)).to.equal(2)
			expect(#StoreTabRules.tidyRows({ wide("a", true), wide("b") }, 3)).to.equal(2)
			-- two at most in the top row
			local three =
				StoreTabRules.rows({ wide("a", true), wide("b", true), wide("c", true) }, 3)
			expect(#three).to.equal(2)
			expect(#three[1]).to.equal(2)
		end)
	end)

	describe("StoreTabRules shopLook (issue 2335)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.LOOK_FLAG]).to.equal(true)
		end)

		it("orders Featured: pack, next coin step, CatPass, best passes, four at most", function()
			local list = {
				card("DoubleCoins"),
				card("TripleCoins"),
				card("SecondBuilder"),
				card("GoldenSponge", false, 198),
				card("Lou", true),
				card("SecondPetSlot"),
			}
			list[2].locked = true
			local input: StoreTabRules.Input = {
				passes = list,
				crates = {},
				starter = { price = 199, name = "Pack" },
				catPass = true,
				catPassPrice = 299,
			}
			local first = StoreTabRules.featuredLook(input)
			expect(table.concat(keys(first), ",")).to.equal(
				"StarterPack,DoubleCoins,CatPass,SecondBuilder"
			)
			expect(first[3].price).to.equal(299)
			input.starter = nil
			input.catPass = false
			expect(table.concat(keys(StoreTabRules.featuredLook(input)), ",")).to.equal(
				"DoubleCoins,SecondBuilder,GoldenSponge,SecondPetSlot"
			)
			-- 2x owned: 3x is the next step; owned passes never show
			list[1].owned = true
			list[2].locked = nil
			list[3].owned = true
			expect(table.concat(keys(StoreTabRules.featuredLook(input)), ",")).to.equal(
				"TripleCoins,GoldenSponge,SecondPetSlot"
			)
			expect(#StoreTabRules.featuredLook({ passes = {}, crates = {}, catPass = false })).to.equal(
				0
			)
		end)

		it(
			"puts the Thank You card after the CatPass, only with a price (thankYouItem, issue 2426)",
			function()
				local input: StoreTabRules.Input = {
					passes = { card("DoubleCoins"), card("SecondBuilder"), card("SecondPetSlot") },
					crates = {},
					starter = nil,
					catPass = true,
					catPassPrice = 299,
					thankYouPrice = 25,
				}
				local look = StoreTabRules.featuredLook(input)
				expect(table.concat(keys(look), ",")).to.equal(
					"DoubleCoins,CatPass,ThankYou,SecondBuilder"
				)
				local thanks = look[3]
				expect(thanks.kind).to.equal("thankyou")
				expect(thanks.name).to.equal("Thank You")
				expect(thanks.icon).to.equal(StoreTabRules.THANK_YOU_ICON)
				expect(thanks.price).to.equal(25)
				expect(thanks.owned).to.equal(false) -- never "Yours": it looks the same after a buy
				expect(StoreTabRules.tagOf(thanks.key, nil)).to.equal(nil) -- no count, no timer, no tag
				-- the old look: after the pack and the sale, before the two best passes
				local plain = keys(StoreTabRules.entries("Featured", input))
				expect(table.concat(plain, ",")).to.equal("ThankYou,DoubleCoins,SecondBuilder")
				-- no price (switch off or the product not made): no card anywhere
				input.thankYouPrice = nil
				expect(table.find(keys(StoreTabRules.featuredLook(input)), "ThankYou")).to.equal(
					nil
				)
				expect(table.find(keys(StoreTabRules.entries("Featured", input)), "ThankYou")).to.equal(
					nil
				)
				input.thankYouPrice = 0
				expect(StoreTabRules.thankYouEntry(input)).to.equal(nil)
				-- only on Featured
				input.thankYouPrice = 25
				for _, id in { "Passes", "Boosts", "Crates", "CatPass", "Codes" } do
					expect(table.find(keys(StoreTabRules.entries(id, input)), "ThankYou")).to.equal(
						nil
					)
				end
			end
		)

		it("tags real numbers only", function()
			expect(StoreTabRules.tagOf("DoubleCoins")).to.equal("+100% coins")
			expect(StoreTabRules.tagOf("GoldenSponge", only({}))).to.equal("+20% coins")
			expect(StoreTabRules.tagOf("GoldenSponge", only({ spongeBig = true }))).to.equal(
				"+200% coins"
			)
			expect(StoreTabRules.tagOf("Nothing")).to.equal(nil)
			for _, words in StoreTabRules.TAGS do
				expect(string.find(string.lower(words), "best", 1, true)).to.equal(nil)
				expect(string.find(words, "%d") ~= nil).to.equal(true)
			end
		end)

		it("fits every tab on the rail with no scrolling, each a full tap", function()
			-- a wide screen: six pills in one column at their size
			expect(select(1, StoreTabRules.rail(6, 428, 50, 44, 10))).to.equal(1)
			expect(select(2, StoreTabRules.rail(6, 428, 50, 44, 10))).to.equal(50)
			-- a small phone: six 59 px pictures do not fit one column of 308, so two columns of three
			local columns, size = StoreTabRules.rail(6, 308, 59, 59, 6)
			expect(columns).to.equal(2)
			expect(size).to.equal(59)
			expect(3 * size + 2 * 6 <= 308).to.equal(true)
			-- a little short: one column, shrunk but never under the tap
			local c2, s2 = StoreTabRules.rail(4, 220, 60, 44, 6)
			expect(c2).to.equal(1)
			expect(s2 >= 44 and 4 * s2 + 3 * 6 <= 220).to.equal(true)
			expect(select(1, StoreTabRules.rail(0, 100, 50, 44, 6))).to.equal(1)
		end)

		it("keeps the phone's tabs in one bar, each a full tap (shopOneBar)", function()
			-- a phone: five 59 px taps in 308, the gap closed up from 6
			local size, gap, scrolls = StoreTabRules.oneBar(5, 308, 59, 59, 6)
			expect(size).to.equal(59)
			expect(gap).to.equal(3)
			expect(scrolls).to.equal(false)
			-- a Galaxy A06: just enough room
			size, gap, scrolls = StoreTabRules.oneBar(5, 297, 59, 59, 6)
			expect(size).to.equal(59)
			expect(gap).to.equal(0)
			expect(scrolls).to.equal(false)
			-- room to spare: the wanted size and gap
			size, gap, scrolls = StoreTabRules.oneBar(3, 308, 59, 44, 6)
			expect(size).to.equal(59)
			expect(gap).to.equal(6)
			expect(scrolls).to.equal(false)
		end)

		it(
			"scrolls the bar when it cannot fit, with half a tab at its foot (shopOneBar)",
			function()
				for _, room in { 200, 268, 280, 308 } do
					local size, gap, scrolls = StoreTabRules.oneBar(7, room, 59, 59, 6)
					expect(scrolls).to.equal(true)
					expect(size).to.equal(59)
					local foot = room % (size + gap) -- how much of the last tab in view shows
					expect(foot > size * 0.35 and foot < size * 0.75).to.equal(true)
				end
				expect(StoreTabRules.oneBarScroll(1, 7, 308, 59, 10)).to.equal(0)
				expect(StoreTabRules.oneBarScroll(7, 7, 308, 59, 10)).to.equal(
					7 * 59 + 6 * 10 - 308
				)
			end
		)
	end)
	describe("StoreTabRules Every Pass (issue 2475, switch allPasses)", function()
		local function input(every: any): StoreTabRules.Input
			return {
				passes = passes,
				crates = {},
				starter = { price = 199, name = "Pack" },
				catPass = false,
				everyPass = every,
			}
		end
		local saving = { price = 599, each = 945, save = "Save 346 (36%)", owned = false }

		it("has no card without its numbers", function()
			for _, id in { "Featured", "Passes" } do
				expect(table.find(keys(StoreTabRules.entries(id, input(nil))), "AllPasses")).to.equal(
					nil
				)
			end
			expect(table.find(keys(StoreTabRules.featuredLook(input(nil))), "AllPasses")).to.equal(
				nil
			)
		end)

		it("comes right after the pack on Featured and first on Passes, never on Boosts", function()
			local featured = keys(StoreTabRules.entries("Featured", input(saving)))
			expect(featured[1]).to.equal("StarterPack")
			expect(featured[2]).to.equal("AllPasses")
			local look = keys(StoreTabRules.featuredLook(input(saving)))
			expect(look[2]).to.equal("AllPasses")
			expect(keys(StoreTabRules.entries("Passes", input(saving)))[1]).to.equal("AllPasses")
			expect(table.find(keys(StoreTabRules.entries("Boosts", input(saving))), "AllPasses")).to.equal(
				nil
			)
		end)

		it("carries the real numbers and never a sale price", function()
			local entry = StoreTabRules.everyPassEntry(input(saving))
			assert(entry, "a card")
			expect(entry.kind).to.equal("everypass")
			expect(entry.was).to.equal(nil) -- no "50% off" tag
			expect(entry.each).to.equal(945)
			expect(entry.save).to.equal("Save 346 (36%)")
			expect(entry.wide).to.equal(true)
		end)

		it("once owned leaves Featured and says Yours at the end of Passes", function()
			local owned = { price = 599, owned = true }
			expect(table.find(keys(StoreTabRules.entries("Featured", input(owned))), "AllPasses")).to.equal(
				nil
			)
			local tab = StoreTabRules.entries("Passes", input(owned))
			local at = table.find(keys(tab), "AllPasses")
			assert(at, "still on Passes")
			expect(tab[at].owned).to.equal(true)
			for index, entry in tab do
				if not entry.owned then
					expect(index < at).to.equal(true) -- with the owned ones, after everything still for sale
				end
			end
		end)
	end)
	describe("StoreTabRules featuredFull (issue 2680)", function()
		local all = { "DoubleCoins", "SecondBuilder", "Lou", "SecondPetSlot", "GoldenSponge" }
		local function shop(owned: { [string]: boolean }): { ShopViewRules.Card }
			local out: { ShopViewRules.Card } = {}
			for _, key in all do
				table.insert(out, card(key, owned[key] == true))
			end
			return out
		end
		local function input(owned: { [string]: boolean }, full: boolean): StoreTabRules.Input
			return {
				passes = shop(owned),
				crates = {},
				starter = nil,
				catPass = false,
				buyersFirst = true,
				fillOwned = full,
			}
		end

		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.FULL_FLAG]).to.equal(true)
		end)

		it("starts with the same picks", function()
			expect(table.concat(keys(StoreTabRules.featuredLook(input({}, true))), ",")).to.equal(
				table.concat(keys(StoreTabRules.featuredLook(input({}, false))), ",")
			)
		end)

		it("puts the next pass not owned in a bought pass's place", function()
			local list = StoreTabRules.featuredLook(input({ SecondBuilder = true }, true))
			expect(#list).to.equal(StoreTabRules.FEATURED_MOST)
			expect(table.find(keys(list), "SecondBuilder")).to.equal(nil)
			for _, entry in list do
				expect(entry.owned).to.equal(false)
			end
		end)

		it("fills with owned passes marked Owned once nothing is left, never empty", function()
			local owned: { [string]: boolean } = {}
			for _, key in all do
				owned[key] = true
			end
			expect(#StoreTabRules.featuredLook(input(owned, false))).to.equal(0)
			local list = StoreTabRules.featuredLook(input(owned, true))
			expect(#list).to.equal(StoreTabRules.FEATURED_MOST)
			expect(list[1].key).to.equal("DoubleCoins")
			for _, entry in list do
				expect(entry.owned).to.equal(true)
				expect(entry.filler).to.equal(true)
			end
			local old = StoreTabRules.entries("Featured", input(owned, true))
			expect(#old).to.equal(StoreTabRules.FEATURED_MOST)
		end)

		it("puts what is for sale before owned fillers", function()
			local list = StoreTabRules.featuredLook(
				input(
					{ DoubleCoins = true, SecondBuilder = true, Lou = true, SecondPetSlot = true },
					true
				)
			)
			expect(#list).to.equal(StoreTabRules.FEATURED_MOST)
			expect(list[1].key).to.equal("GoldenSponge")
			expect(list[1].filler).to.equal(nil)
			expect(list[2].filler).to.equal(true)
		end)

		it("keeps Every Pass on Featured while it saves, and an owned one fills first", function()
			local sale = input({}, true)
			sale.everyPass = { price = 599, each = 945, save = "Save 346 (36%)", owned = false }
			expect(StoreTabRules.featuredLook(sale)[1].key).to.equal("AllPasses")
			local owned: { [string]: boolean } = {}
			for _, key in all do
				owned[key] = true
			end
			local done = input(owned, true)
			done.everyPass = { price = 599, each = nil, save = nil, owned = true }
			local list = StoreTabRules.featuredLook(done)
			expect(list[1].key).to.equal("AllPasses")
			expect(list[1].filler).to.equal(true)
			expect(#list).to.equal(StoreTabRules.FEATURED_MOST)
		end)
	end)
end
