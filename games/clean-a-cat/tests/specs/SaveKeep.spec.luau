--!strict
-- SaveKeep (issue 1469, switch saveKeep): a save entry this server does not know stays in the save.
--
-- The first half tests SaveKeep's own functions. The second half does, with the real rules modules, exactly what
-- each service does with its part of the save (IndexService.stamp, WindowService.addResident, BuildService's
-- stateOf and creditsOf, HotelService's staysOf), on a save a newer server wrote.
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local SaveKeep = require(ReplicatedStorage.Shared.SaveKeep)
	local BuildRules = require(ReplicatedStorage.Shared.BuildRules)
	local CatRules = require(ReplicatedStorage.Shared.CatRules)
	local FinishRules = require(ReplicatedStorage.Shared.FinishRules)
	local HotelRules = require(ReplicatedStorage.Shared.HotelRules)
	local IndexRules = require(ReplicatedStorage.Shared.IndexRules)
	local WindowRules = require(ReplicatedStorage.Shared.WindowRules)

	type Table = { [any]: any }

	local function isCat(name: string): boolean
		return CatRules.rarityOf(name) ~= nil
	end

	local function count(map: Table): number
		local n = 0
		for _ in map do
			n += 1
		end
		return n
	end

	-- a stranger for the plain tests: a table that says so
	local function marked(_key: string, value: unknown): boolean
		return type(value) == "table" and (value :: Table).future == true
	end

	describe("SaveKeep.strangersOf and putBack", function()
		it("finds the strangers of a map and nothing else", function()
			local a = { future = true }
			local found = SaveKeep.strangersOf(
				{ a = a, b = { future = false }, c = "text", [7] = { future = true } },
				marked
			)
			expect(found.a).to.equal(a)
			expect(count(found)).to.equal(1)
			expect(count(SaveKeep.strangersOf("broken", marked))).to.equal(0)
			expect(count(SaveKeep.strangersOf(nil, marked))).to.equal(0)
		end)

		it("puts them back beside the checked entries, as the very same values", function()
			local a = { future = true, anything = { 1, 2, 3 } }
			local checked: { [string]: any } = { known = { n = 1 } }
			local out = SaveKeep.putBack(checked, { known = { n = 99 }, a = a, junk = 5 }, marked)
			expect(out).to.equal(checked)
			expect(out.a).to.equal(a)
			expect(out.known.n).to.equal(1)
			expect(out.junk).to.equal(nil)
		end)

		it("never writes over an entry the server checked", function()
			local checked: { [string]: any } = { a = { mine = true } }
			SaveKeep.putBack(checked, { a = { future = true } }, marked)
			expect(checked.a.mine).to.equal(true)
		end)
	end)

	describe("SaveKeep.strangersIn and addBack", function()
		local function markedItem(value: unknown): boolean
			return marked("", value)
		end

		it("keeps the strangers of a list in order, after the checked entries", function()
			local a, b = { future = true, n = 1 }, { future = true, n = 2 }
			local raw = { a, { n = 0 }, "text", b }
			local found = SaveKeep.strangersIn(raw, markedItem)
			expect(#found).to.equal(2)
			expect(found[1]).to.equal(a)
			expect(found[2]).to.equal(b)
			local out = SaveKeep.addBack({ { n = 0 } :: any }, raw, markedItem)
			expect(#out).to.equal(3)
			expect(out[2]).to.equal(a)
			expect(out[3]).to.equal(b)
			expect(#SaveKeep.strangersIn("broken", markedItem)).to.equal(0)
		end)
	end)

	describe("SaveKeep.park and restore", function()
		it("parks a stranger once, and gives nil when nothing is parked", function()
			expect(SaveKeep.park({ a = { n = 1 } }, nil, marked)).to.equal(nil)
			expect(SaveKeep.park("broken", "broken", marked)).to.equal(nil)
			local a = { future = true }
			local kept = SaveKeep.park({ a = a, b = { n = 1 } }, nil, marked) :: { SaveKeep.Parked }
			expect(#kept).to.equal(1)
			expect(kept[1].key).to.equal("a")
			expect(kept[1].value).to.equal(a)
			-- the service has not written its checked map yet and reads the save again: no second copy
			local again = SaveKeep.park({ a = a }, kept, marked) :: { SaveKeep.Parked }
			expect(#again).to.equal(1)
		end)

		it(
			"keeps what was parked before, drops a broken parked entry, and stops at the cap",
			function()
				local old = { future = true, n = 1 }
				local kept = SaveKeep.park(
					{ a = { future = true, n = 2 } },
					{ { key = "a", value = old }, "junk", { key = 5, value = {} }, { key = "x" } },
					marked
				) :: { SaveKeep.Parked }
				expect(#kept).to.equal(2)
				expect(kept[1].value).to.equal(old)
				expect((kept[2].value :: Table).n).to.equal(2)

				local full = {}
				for i = 1, SaveKeep.MAX_PARKED do
					table.insert(full, { key = "k" .. i, value = { future = true } })
				end
				local capped =
					SaveKeep.park({ more = { future = true } }, full, marked) :: { SaveKeep.Parked }
				expect(#capped).to.equal(SaveKeep.MAX_PARKED)
			end
		)

		it("puts a parked entry back when the server knows it and its key is free", function()
			local function knows(_key: string, value: unknown): Table?
				local v = value :: Table
				return if v.ok then { was = v } else nil
			end
			local first, second, unknown =
				{ ok = true, n = 1 }, { ok = true, n = 2 }, { ok = false }
			local kept = {
				{ key = "a", value = first },
				{ key = "a", value = second },
				{ key = "b", value = unknown },
				{ key = "c", value = { ok = true } },
			}
			local into: { [string]: Table } = { c = { busy = true } }
			local left = SaveKeep.restore(kept, into, knows) :: { SaveKeep.Parked }
			expect(into.a.was).to.equal(first) -- the oldest goes back first
			expect(into.b).to.equal(nil)
			expect(into.c.busy).to.equal(true)
			expect(#left).to.equal(3)
			expect(left[1].value).to.equal(second) -- its key is taken now
			expect(left[2].value).to.equal(unknown) -- still not known
			expect(left[3].key).to.equal("c") -- its place is busy

			into.a = nil :: any
			into.c = nil :: any
			local later = SaveKeep.restore(left, into, knows) :: { SaveKeep.Parked }
			expect(into.a.was).to.equal(second)
			expect(into.c).to.be.ok()
			expect(#later).to.equal(1)
			expect(SaveKeep.restore(nil, into, knows)).to.equal(nil)
			expect(SaveKeep.restore({ { key = "z", value = { ok = true } } }, into, knows)).to.equal(
				nil
			)
		end)
	end)

	describe("a save a newer server wrote, on this server", function()
		local known = CatRules.roster().Common[1]

		it("the Cat Index keeps a stamp for a cat this server does not know", function()
			local future = { washed = true, resident = true }
			local raw: Table =
				{ [known] = { washed = true }, CatFromTheFuture = future, Broken = "x", [3] = {} }
			local function isStranger(name: string, entry: unknown): boolean
				return IndexRules.isStranger(name, entry, isCat)
			end
			-- IndexService.stamp
			local index = SaveKeep.putBack(IndexRules.clean(raw, isCat), raw, isStranger)
			expect((index :: Table).CatFromTheFuture).to.equal(future)
			expect(index[known].washed).to.equal(true)
			expect((index :: Table).Broken).to.equal(nil)
			expect((index :: Table)[3]).to.equal(nil)
			-- what is counted and sent is still only what this server knows
			expect(IndexRules.washedCount(index, { known, "CatFromTheFuture" })).to.equal(2)
			expect(IndexRules.washedCount(index, { known })).to.equal(1)
			expect(IndexRules.clean(index, isCat).CatFromTheFuture).to.equal(nil)
			-- and a second stamp keeps it again
			local again = SaveKeep.putBack(IndexRules.clean(index, isCat), index, isStranger)
			expect((again :: Table).CatFromTheFuture).to.equal(future)
		end)

		it("the window keeps a cat this server does not know, and counts its cushion", function()
			local future = { cat = "CatFromTheFuture", bow = "Silk", since = 5 }
			local raw: Table =
				{ { cat = known, since = 1 }, future, "junk", { cat = known, since = 2 } }
			local function isStranger(entry: unknown): boolean
				return WindowRules.isStranger(entry, isCat)
			end
			-- WindowService.addResident
			local residents = WindowRules.validResidents(raw, isCat)
			expect(#residents).to.equal(2)
			expect(#SaveKeep.strangersIn(raw, isStranger)).to.equal(1)
			table.insert(residents, { cat = known, since = 3 })
			local saved = SaveKeep.addBack(residents, raw, isStranger)
			expect(#saved).to.equal(4)
			expect(saved[4]).to.equal(future)
			-- this server still sees only its own three, in order
			local seen = WindowRules.validResidents(saved, isCat)
			expect(#seen).to.equal(3)
			expect(seen[3].since).to.equal(3)
			expect(WindowRules.isStranger({ cat = known }, isCat)).to.equal(false)
			expect(WindowRules.isStranger({ bow = "Silk" }, isCat)).to.equal(false)
			expect(WindowRules.isStranger("junk", isCat)).to.equal(false)
		end)

		it(
			"a running build of an item this server does not know is parked, then put back",
			function()
				local future = { item = "TubFromTheFuture", endsAt = 5000, extra = "kept" }
				local save: Table = {
					builds = { station = future, room = { item = "VipRoom", endsAt = 900 } },
				}
				-- BuildService.stateOf on this server
				local builds = BuildRules.cleanBuilds(save.builds)
				local kept = SaveKeep.park(save.builds, save.keptBuilds, BuildRules.isStranger)
				save.keptBuilds = SaveKeep.restore(
					kept,
					builds,
					function(slot: string, raw: unknown): BuildRules.Build?
						return BuildRules.cleanBuilds({ [slot] = raw })[slot]
					end
				)
				save.builds = builds
				expect(builds.station).to.equal(nil) -- the slot is free here
				expect(builds.room.item).to.equal("VipRoom")
				expect(#save.keptBuilds).to.equal(1)
				expect(save.keptBuilds[1].key).to.equal("station")
				expect(save.keptBuilds[1].value).to.equal(future)

				-- a second read changes nothing
				local second =
					SaveKeep.park(save.builds, save.keptBuilds, BuildRules.isStranger) :: { SaveKeep.Parked }
				expect(#second).to.equal(1)

				-- the player starts a Dryer in the free slot here, then joins a server that knows the future tub
				save.builds.station = { item = "Dryer", endsAt = 100 }
				local function newer(_slot: string, raw: unknown): BuildRules.Build?
					local e = raw :: Table
					return { item = e.item, endsAt = e.endsAt }
				end
				local busy =
					SaveKeep.restore(save.keptBuilds, save.builds, newer) :: { SaveKeep.Parked }
				expect(save.builds.station.item).to.equal("Dryer") -- never written over
				expect(#busy).to.equal(1)
				save.builds.station = nil
				expect(SaveKeep.restore(busy, save.builds, newer)).to.equal(nil)
				expect(save.builds.station.item).to.equal("TubFromTheFuture")
				expect(save.builds.station.endsAt).to.equal(5000)
			end
		)

		it("only a well formed build of an unknown item or slot is a stranger", function()
			expect(BuildRules.isStranger("station", { item = "TubFromTheFuture", endsAt = 5 })).to.equal(
				true
			)
			expect(BuildRules.isStranger("slotFromTheFuture", { item = "Dryer", endsAt = 5 })).to.equal(
				true
			)
			expect(BuildRules.isStranger("station", { item = "Dryer", endsAt = 5 })).to.equal(false)
			expect(BuildRules.isStranger("room", { item = "Dryer", endsAt = 5 })).to.equal(false) -- wrong slot: broken
			expect(BuildRules.isStranger("station", { item = "TubFromTheFuture", endsAt = 0 / 0 })).to.equal(
				false
			)
			expect(BuildRules.isStranger("station", { item = 5, endsAt = 5 })).to.equal(false)
			expect(BuildRules.isStranger("station", "junk")).to.equal(false)
		end)

		it(
			"a Finish now credit of a tier this server does not have stays, and is never spent",
			function()
				local top = #FinishRules.TIERS
				local future = tostring(top + 1)
				local raw: Table =
					{ ["1"] = 2, [future] = 3, ["0"] = 1, ["1.5"] = 1, name = 4, ["01"] = 1 }
				-- BuildService.creditsOf
				local credits =
					SaveKeep.putBack(FinishRules.cleanCredits(raw), raw, FinishRules.isStranger)
				expect(credits["1"]).to.equal(2)
				expect(credits[future]).to.equal(3)
				expect(count(credits)).to.equal(2)
				expect(FinishRules.creditFor(credits, top)).to.equal(nil)
				expect(FinishRules.cleanCredits(credits)[future]).to.equal(nil) -- what the client reads
				expect(FinishRules.isStranger(future, 0)).to.equal(false)
				expect(FinishRules.isStranger(future, "many")).to.equal(false)
			end
		)

		it("a hotel stay this server does not know is parked unpaid, then put back", function()
			local hours = next(HotelRules.STAY_PAY) :: number
			local future = {
				kind = "CatFromTheFuture",
				hours = hours,
				endsAt = 7000,
				rarity = "Common",
				extra = 1,
			}
			local mine = { kind = known, hours = hours, endsAt = 800 }
			local hotel: Table = { stays = { ["1"] = future, ["2"] = mine, ["3"] = "junk" } }
			-- HotelService.staysOf on this server
			local stays = HotelRules.cleanStays(hotel.stays)
			local kept = SaveKeep.park(hotel.stays, hotel.kept, HotelRules.isStranger)
			hotel.kept = SaveKeep.restore(kept, stays, HotelRules.checkedStay)
			hotel.stays = stays
			expect(stays["1"]).to.equal(nil)
			expect(stays["2"].kind).to.equal(known)
			expect(#hotel.kept).to.equal(1)
			expect(hotel.kept[1].key).to.equal("1")
			expect(hotel.kept[1].value).to.equal(future)

			-- a stay this server knows that was parked (by an older server still) goes back into its free room
			local back = { kind = known, hours = hours, endsAt = 900 }
			local left = SaveKeep.restore(
				{ { key = "3", value = back }, { key = "2", value = back } },
				stays,
				HotelRules.checkedStay
			) :: { SaveKeep.Parked }
			expect(stays["3"].endsAt).to.equal(900)
			expect(stays["2"].endsAt).to.equal(800) -- room 2 is taken: not written over
			expect(#left).to.equal(1)
		end)

		it("only a well formed stay with an unknown cat, length or room is a stranger", function()
			local hours = next(HotelRules.STAY_PAY) :: number
			local beyond = tostring(HotelRules.MAX_ROOMS + 1)
			expect(
				HotelRules.isStranger("1", { kind = "CatFromTheFuture", hours = hours, endsAt = 5 })
			).to.equal(true)
			expect(HotelRules.isStranger("1", { kind = known, hours = 12345, endsAt = 5 })).to.equal(
				true
			)
			expect(HotelRules.isStranger(beyond, { kind = known, hours = hours, endsAt = 5 })).to.equal(
				true
			)
			expect(HotelRules.isStranger("1", { kind = known, hours = hours, endsAt = 5 })).to.equal(
				false
			)
			expect(HotelRules.isStranger("1", { kind = known, hours = hours, endsAt = 0 / 0 })).to.equal(
				false
			)
			expect(HotelRules.isStranger("1", { hours = hours, endsAt = 5 })).to.equal(false)
			expect(HotelRules.isStranger("1", "junk")).to.equal(false)
			expect(HotelRules.checkedStay(beyond, { kind = known, hours = hours, endsAt = 5 })).to.equal(
				nil
			)
			expect(HotelRules.checkedStay("1.5", { kind = known, hours = hours, endsAt = 5 })).to.equal(
				nil
			)
		end)
	end)
end
