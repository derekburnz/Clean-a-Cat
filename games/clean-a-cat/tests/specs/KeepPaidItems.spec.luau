--!strict
-- keepPaidItems (issue 2963): what a player paid for or won stays in the save when a server that does not know it
-- writes that part back. Each case does what the service does with the real rules modules, on a save a newer server
-- wrote: LooksPackService's grant (LooksPackRules.add), BellService.give (ChristmasRules.keepOwned and keepSources)
-- and SupplyService's first read (SupplyRules.clean).
return function()
	local Shared = (game:GetService("ReplicatedStorage") :: any).Shared
	local ChristmasRules = require(Shared.ChristmasRules)
	local LiveFlags = require(Shared.LiveFlags)
	local LooksPackRules = require(Shared.LooksPackRules)
	local SaveKeep = require(Shared.SaveKeep)
	local SupplyRules = require(Shared.SupplyRules)

	local known = ChristmasRules.ITEMS[1].id
	local other = ChristmasRules.ITEMS[2].id

	describe("keepPaidItems switch", function()
		it("is listed and starts off", function()
			expect(table.find(LiveFlags.KEYS, SaveKeep.PAID_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SaveKeep.PAID_FLAG]).to.equal(true)
		end)
	end)

	describe("SaveKeep.keepIds", function()
		it(
			"adds the unknown text ids once each, after the checked ones, and leaves the checked list alone",
			function()
				local checked = { "A" }
				local out = SaveKeep.keepIds(
					checked,
					{ "A", "Future", 5, "", "Future", "Later" },
					function(id)
						return id == "A"
					end
				)
				expect(out).to.deepEqual({ "A", "Future", "Later" })
				expect(#checked).to.equal(1)
				expect(SaveKeep.keepIds(checked, "broken", function()
					return false
				end)).to.deepEqual({ "A" })
			end
		)

		it("keeps at most MAX_PARKED strangers", function()
			local raw = {}
			for i = 1, SaveKeep.MAX_PARKED + 10 do
				table.insert(raw, `Future{i}`)
			end
			local out = SaveKeep.keepIds({}, raw, function()
				return false
			end)
			expect(#out).to.equal(SaveKeep.MAX_PARKED)
		end)
	end)

	describe("looks packs (LooksPackService grant)", function()
		it("keeps a pack key this server does not know when it adds a pack", function()
			local packs, isNew = LooksPackRules.add({ "FuturePack" }, "RoyalPack", true)
			expect(isNew).to.equal(true)
			expect(packs).to.deepEqual({ "RoyalPack", "FuturePack" })
		end)

		it("keeps it on a repeat grant too, and still says it was not new", function()
			local packs, isNew =
				LooksPackRules.add({ "StylishPack", "FuturePack" }, "StylishPack", true)
			expect(isNew).to.equal(false)
			expect(packs).to.deepEqual({ "StylishPack", "FuturePack" })
		end)

		it("reads only known packs, so an unknown key gives nothing and is never owned", function()
			local packs = LooksPackRules.add({ "FuturePack" }, "RoyalPack", true)
			expect(LooksPackRules.clean(packs)).to.deepEqual({ "RoyalPack" })
			expect(LooksPackRules.owns(packs, "FuturePack")).to.equal(false)
			expect(#LooksPackRules.items(LooksPackRules.clean(packs)).outfit).to.equal(2)
		end)

		it("drops it with the switch off, as before", function()
			local packs = LooksPackRules.add({ "FuturePack" }, "RoyalPack")
			expect(packs).to.deepEqual({ "RoyalPack" })
		end)
	end)

	describe("Winter Bells items (BellService.give)", function()
		-- the write BellService.give makes with the switch on
		local function give(save: { [string]: any }, id: string, source: string)
			local owned = ChristmasRules.cleanOwned(save.bellsItems)
			local had = table.find(owned, id) ~= nil
			local sources = ChristmasRules.cleanSources(save.bellsSource)
			sources[id] = ChristmasRules.upgraded(sources, id, had, source)
			save.bellsSource = ChristmasRules.keepSources(sources, save.bellsSource)
			if not had then
				table.insert(owned, id)
				save.bellsItems = ChristmasRules.keepOwned(owned, save.bellsItems)
			end
			return owned
		end

		it("keeps an item and its Robux source this server does not know", function()
			local save: { [string]: any } = {
				bellsItems = { known, "FutureHat" },
				bellsSource = { [known] = "bells", FutureHat = "robux" },
			}
			local owned = give(save, other, "present")
			expect(save.bellsItems).to.deepEqual({ known, other, "FutureHat" })
			expect(save.bellsSource.FutureHat).to.equal("robux")
			expect(save.bellsSource[other]).to.equal("present")
			-- the list the service sends to the client holds known items only
			expect(table.find(owned, "FutureHat")).to.equal(nil)
		end)

		it("reads only known items, so the stranger counts for nothing here", function()
			local save: { [string]: any } =
				{ bellsItems = { "FutureHat" }, bellsSource = { FutureHat = "bells" } }
			give(save, known, "bells")
			expect(ChristmasRules.cleanOwned(save.bellsItems)).to.deepEqual({ known })
			expect(ChristmasRules.cleanSources(save.bellsSource).FutureHat).to.equal(nil)
		end)

		it(
			"keeps a source with a word this server does not know only for an item it does not know",
			function()
				local sources = ChristmasRules.keepSources(
					{},
					{ FutureHat = "futureWord", [known] = "futureWord", X = 5 }
				)
				expect(sources.FutureHat).to.equal("futureWord")
				expect(sources[known]).to.equal(nil)
				expect(sources.X).to.equal(nil)
			end
		)
	end)

	describe("supplies (SupplyService first read)", function()
		local item = SupplyRules.ITEMS[1]

		it(
			"keeps a supply this server does not know, with its count, beside the known ones",
			function()
				local clean = SupplyRules.clean({ [item] = 3, FutureSoap = 4, Junk = "x" }, true)
				expect(clean[item]).to.equal(3)
				expect(clean.FutureSoap).to.equal(4)
				expect(clean.Junk).to.equal(nil)
				expect(SupplyRules.text(clean)).to.equal(SupplyRules.text({ [item] = 3 }))
			end
		)

		it("drops it with the switch off, as before", function()
			expect(SupplyRules.clean({ FutureSoap = 4 }).FutureSoap).to.equal(nil)
		end)
	end)
end
