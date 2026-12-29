--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function()
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local PreloadRules = require(Shared:WaitForChild("PreloadRules"))
	local ShopPageRules = require(Shared:WaitForChild("ShopPageRules"))
	local ShopTrackRules = require(Shared:WaitForChild("ShopTrackRules"))
	local StoreTabRules = require(Shared:WaitForChild("StoreTabRules"))

	local ON = {
		shopPage = true,
		storeTabs = true,
		shopLook = true,
		shopTrim = true,
		looksPacks = true,
		catPass = true,
		codes = true,
	}
	local function only(flags: { [string]: boolean }): (string) -> boolean
		return function(flag: string): boolean
			return flags[flag] == true
		end
	end
	local isOn = only(ON)

	local function card(key: string, owned: boolean?): any
		return {
			key = key,
			name = key,
			text = "",
			icon = "Star",
			price = 99,
			owned = owned == true,
		}
	end
	local function input(changes: { [string]: any }?): any
		local out: { [string]: any } = {
			passes = {
				card("DoubleCoins"),
				card("GoldenSponge"),
				card("Lou", true),
				card("SecondPetSlot"),
			},
			crates = { { key = "CrateOne", label = "1 crate", price = 49 } },
			starter = { price = 99, name = "Spa Starter Pack" },
			catPass = true,
			catPassPrice = 299,
			thankYouPrice = 25,
			everyPass = { price = 399, each = 1071, save = "Save 672 (60%)", owned = false },
			packs = { { key = "StylishPack", price = 199, owned = false } },
			boostsInPasses = true,
			starterInPasses = true,
		}
		for key, value in changes or {} do
			out[key] = if value == "none" then nil else value
		end
		return out
	end
	local function ids(sections: { ShopPageRules.Section }): string
		local out: { string } = {}
		for _, section in sections do
			table.insert(out, section.id)
		end
		return table.concat(out, " ")
	end
	local function keys(section: ShopPageRules.Section?): string
		local out: { string } = {}
		for _, entry in if section then section.entries else {} do
			table.insert(out, entry.key)
		end
		return table.concat(out, " ")
	end

	describe("ShopPageRules (shopPage, issue 4752)", function()
		it("is off by default and needs the look it is drawn with", function()
			expect(LiveFlags.isOnForAll("shopPage")).to.equal(false)
			expect(ShopPageRules.on(isOn)).to.equal(true)
			for _, needs in { "shopPage", "storeTabs", "shopLook" } do
				local less = table.clone(ON) :: any
				less[needs] = nil
				expect(ShopPageRules.on(only(less))).to.equal(false)
			end
		end)

		it("puts the best offers first and the codes last, and no crates", function()
			local sections = ShopPageRules.sections(input(), isOn)
			expect(ids(sections)).to.equal("Featured CatPass Boosts Passes Packs Codes")
			expect(keys(sections[1])).to.equal("StarterPack")
			expect(keys(sections[3])).to.equal("DoubleCoins")
			expect(keys(sections[4])).to.equal("AllPasses GoldenSponge SecondPetSlot Lou ThankYou")
			expect(sections[4].entries[1].wide).to.equal(true)
		end)

		it(
			"puts 2x Coins under the Starter Pack and the CatPass after the passes (shopCheapFirst)",
			function()
				expect(LiveFlags.isOnForAll("shopCheapFirst")).to.equal(false)
				local flags = table.clone(ON) :: any
				flags.shopCheapFirst = true
				local cheap = only(flags)
				local sections = ShopPageRules.sections(input(), cheap)
				expect(ids(sections)).to.equal("Featured Boosts Passes CatPass Packs Codes")
				expect(keys(sections[2])).to.equal("DoubleCoins")
				local noPack = ShopPageRules.sections(input({ starter = "none" }), cheap)
				expect(ids(noPack)).to.equal("Boosts Passes CatPass Packs Codes")
				local noSeason = ShopPageRules.sections(input({ catPass = false }), cheap)
				expect(ids(noSeason)).to.equal("Featured Boosts Passes Packs Codes")
				-- with 2x owned the next step leads its section
				local owned = input({ passes = { card("DoubleCoins", true), card("TripleCoins") } })
				expect(keys(ShopPageRules.sections(owned, cheap)[2])).to.equal(
					"TripleCoins DoubleCoins"
				)
				expect(table.concat(ShopPageRules.always(cheap, true), " ")).to.equal(
					"Boosts Passes CatPass Packs Codes"
				)
				-- the same cards at the same prices, only in another order
				local function priced(list: { ShopPageRules.Section }): { string }
					local out: { string } = {}
					for _, section in list do
						for _, entry in section.entries do
							table.insert(out, `{entry.key} {entry.price} {entry.was} {entry.each}`)
						end
					end
					table.sort(out)
					return out
				end
				expect(table.concat(priced(sections), "|")).to.equal(
					table.concat(priced(ShopPageRules.sections(input(), isOn)), "|")
				)
			end
		)

		it("leaves out a section with nothing in it", function()
			local rests = input({ starter = "none", catPass = false, packs = "none" })
			expect(ids(ShopPageRules.sections(rests, isOn))).to.equal("Boosts Passes Codes")
			local bare = input({
				starter = "none",
				catPass = false,
				packs = "none",
				passes = {},
				everyPass = "none",
				thankYouPrice = "none",
			})
			expect(ids(ShopPageRules.sections(bare, isOn))).to.equal("Codes")
			expect(#ShopPageRules.sections(bare, only({}))).to.equal(0)
		end)

		it("lands on the section asked for, else on the first", function()
			local sections = ShopPageRules.sections(input(), isOn)
			expect(ShopPageRules.clean("Boosts", sections)).to.equal("Boosts")
			expect(ShopPageRules.clean("Crates", sections)).to.equal("Featured")
			local rests = ShopPageRules.sections(input({ starter = "none", catPass = false }), isOn)
			expect(ShopPageRules.clean("CatPass", rests)).to.equal("Boosts")
			expect(ShopPageRules.clean("Codes", {})).to.equal("Featured")
		end)

		it("counts by names the server knows", function()
			local sections = ShopPageRules.sections(input(), isOn)
			for _, section in sections do
				expect(table.find(ShopTrackRules.TABS, section.id)).never.to.equal(nil)
				for _, entry in section.entries do
					expect(table.find(ShopTrackRules.ITEMS, entry.key)).never.to.equal(nil)
				end
			end
			expect(ShopPageRules.sectionOf("GoldenSponge", sections)).to.equal("Passes")
			expect(ShopPageRules.sectionOf("CrateOne", sections)).to.equal(nil)
			local always = ShopPageRules.always(isOn, true)
			expect(table.concat(always, " ")).to.equal("CatPass Boosts Passes Packs Codes")
			expect(table.find(ShopPageRules.always(isOn, false), "CatPass")).to.equal(nil)
			local seen: { [string]: boolean } = {}
			for _, id in always do
				seen[id] = true
			end
			expect(ShopTrackRules.tabsWord(seen, always)).to.equal("All tabs")
		end)

		it(
			"has a picture and colours for every card, none of them the buy button's green",
			function()
				for _, key in ShopTrackRules.ITEMS do
					local look = ShopPageRules.lookOf(key)
					for _, hex in { look.top, look.bottom } do
						local colour = Color3.fromHex(hex)
						expect(colour.G > colour.R + 0.1 and colour.G > colour.B + 0.1).to.equal(
							false
						)
					end
					if look.icon then
						expect(table.find(PreloadRules.SHOP_CARDS, look.icon)).never.to.equal(nil)
					end
				end
			end
		)

		it("sees a section once half of what can show of it is in view", function()
			local tops, heights = { 0, 220, 900 }, { 200, 600, 100 }
			local function seen(from: number): string
				local out: { string } = {}
				for index, is in ShopPageRules.inView(tops, heights, from, from + 320) do
					if is then
						table.insert(out, tostring(index))
					end
				end
				return table.concat(out, " ")
			end
			expect(seen(0)).to.equal("1") -- 100 of the second: under half the view
			expect(seen(100)).to.equal("1 2")
			expect(seen(101)).to.equal("2")
			expect(seen(629)).to.equal("2")
			expect(seen(660)).to.equal("2 3")
			expect(seen(2000)).to.equal("")
		end)

		it("knows what stands at the view's top", function()
			local tops = { 8, 220, 900 }
			local function at(from: number): string
				local index, into = ShopPageRules.anchor(tops, from)
				return `{index} {into}`
			end
			expect(at(0)).to.equal("1 -8")
			expect(at(230)).to.equal("2 10")
			expect(at(900)).to.equal("3 0")
			expect((ShopPageRules.anchor({}, 5))).to.equal(1)
		end)

		it("starts a controller on the first section in view", function()
			local tops, heights = { 8, 220, 900 }, { 200, 660, 200 }
			expect(ShopPageRules.startAt(tops, heights, 0, 320)).to.equal(1)
			expect(ShopPageRules.startAt(tops, heights, 230, 550)).to.equal(2)
			expect(ShopPageRules.startAt(tops, heights, 780, 1100)).to.equal(3)
			expect(ShopPageRules.startAt(tops, heights, 5000, 5320)).to.equal(3) -- none in view: the last one over it
		end)

		it("keeps the tabs as they are while it is off", function()
			local off = table.clone(ON) :: any
			off.shopPage = nil
			local words: { string } = {}
			for _, tab in StoreTabRules.tabs(only(off), true) do
				table.insert(words, tab.id)
			end
			expect(table.concat(words, " ")).to.equal("Featured Packs Passes CatPass Codes")
		end)
	end)
end
