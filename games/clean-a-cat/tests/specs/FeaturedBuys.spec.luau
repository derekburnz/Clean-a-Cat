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
	local function keys(entries: { StoreTabRules.Entry }): { string }
		local out: { string } = {}
		for _, entry in entries do
			table.insert(out, entry.key)
		end
		return out
	end
	-- shop order, as Passes.ORDER has it
	local function passes(): { ShopViewRules.Card }
		return {
			card("DoubleCoins"),
			card("TripleCoins"),
			card("QuadCoins"),
			card("SecondBuilder"),
			card("GoldenSponge"),
			card("Lou"),
			card("SecondPetSlot"),
		}
	end
	local function input(buyers: boolean): StoreTabRules.Input
		return {
			passes = passes(),
			crates = {},
			starter = { price = 199, name = "Spa Starter Pack" },
			catPass = true,
			catPassPrice = 199,
			thankYouPrice = 25,
			buyersFirst = buyers,
		}
	end

	describe("featuredBuys (issue 2473)", function()
		it("is off by default", function()
			expect(LiveFlags.OFF_BY_DEFAULT[StoreTabRules.BUYS_FLAG]).to.equal(true)
			expect(table.find(LiveFlags.KEYS, StoreTabRules.BUYS_FLAG) ~= nil).to.equal(true)
		end)

		it("keeps the old Featured with the switch off", function()
			local got = keys(StoreTabRules.featuredLook(input(false)))
			expect(table.find(got, "CatPass") ~= nil).to.equal(true)
			expect(table.find(got, StoreTabRules.THANK_YOU) ~= nil).to.equal(true)
		end)

		it("features the pack, the coin step, Second Builder and Extra Worker", function()
			local got = keys(StoreTabRules.featuredLook(input(true)))
			expect(#got).to.equal(StoreTabRules.FEATURED_MOST)
			expect(got[1]).to.equal("StarterPack")
			expect(got[2]).to.equal("DoubleCoins")
			expect(got[3]).to.equal("SecondBuilder")
			expect(got[4]).to.equal("Lou")
		end)

		it("never puts the CatPass or Thank You card on Featured", function()
			for _, look in { true, false } do
				local list = if look
					then StoreTabRules.featuredLook(input(true))
					else StoreTabRules.entries("Featured", input(true))
				for _, entry in list do
					expect(entry.kind ~= "catpass").to.equal(true)
					expect(entry.kind ~= "thankyou").to.equal(true)
				end
			end
		end)

		it("moves on past owned passes", function()
			local data = input(true)
			data.starter = nil
			for _, pass in data.passes do
				if pass.key == "DoubleCoins" or pass.key == "SecondBuilder" then
					pass.owned = true
				end
			end
			local got = keys(StoreTabRules.featuredLook(data))
			expect(got[1]).to.equal("TripleCoins")
			expect(got[2]).to.equal("Lou")
			expect(got[3]).to.equal("SecondPetSlot")
			expect(got[4]).to.equal("GoldenSponge")
		end)

		it("fills the old Featured with the pack, the coin step and the best passes", function()
			local got = keys(StoreTabRules.entries("Featured", input(true)))
			expect(got[1]).to.equal("StarterPack")
			expect(table.find(got, "SecondBuilder") ~= nil).to.equal(true)
			expect(#got).to.equal(1 + StoreTabRules.FEATURED_BUYS)
		end)

		it("sells the Thank You card at the end of Passes, only with the switch on", function()
			local on = StoreTabRules.entries("Passes", input(true))
			expect(on[#on].kind).to.equal("thankyou")
			local off = StoreTabRules.entries("Passes", input(false))
			expect(off[#off].kind).to.equal("pass")
			for _, entry in StoreTabRules.entries("Boosts", input(true)) do
				expect(entry.kind).to.equal("pass")
			end
		end)
	end)
end
