--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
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
end
