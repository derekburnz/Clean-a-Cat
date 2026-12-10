--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildReadyRules = require(Shared:WaitForChild("BuildReadyRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
	local CatRules = require(Shared:WaitForChild("CatRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local ON = flags({ "builds", "buildCatalogue", "tierSlots" })
	local OFF = flags({ "builds", "tierSlots" })
	local SIGN = flags({ "builds", "buildCatalogue", "tierSlots", "doorSign" })
	local RINSE = flags({ "builds", "buildCatalogue", "tierSlots", "rinser" })
	local PERKS = flags({
		"builds",
		"buildCatalogue",
		"tierSlots",
		"towelRack",
		"groomingRoom",
		"cafeCorner",
	})
	local function all(_id: string): boolean
		return true
	end
	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		error("no row " .. id)
	end

	describe("CatalogueRules", function()
		it("has a build item, a window-only row and a placement for every perk", function()
			for id in CatalogueRules.PERKS do
				local item = BuildRules.ITEMS[id]
				expect(item).to.be.ok()
				expect(item.windowOnly).to.equal(true)
				expect(item.flag).to.equal(CatalogueRules.FLAG)
				expect(table.find(BuildRules.IDS, id)).to.be.ok()
				-- the tub look puts nothing beside the tubs: the tubs themselves change (TubLookRules)
				-- and the hose draws nothing on the rim (issue 2538)
				if string.sub(id, 1, 7) ~= "TubLook" and id ~= "Rinser2" then
					expect(CatalogueRules.PLACES[id]).to.be.ok()
				end
				expect(item.seconds <= 20 * 3600).to.equal(true) -- Growth: no build over 20 h
			end
		end)

		it("is out of the game, the board and the perks while the switch is off", function()
			local stations: { [string]: boolean } = { Counter4 = true, FrontGarden = true }
			expect(table.find(BuildRules.offered(OFF), "Counter1")).never.to.be.ok()
			local tips, patience = BuildRules.cataloguePerks(stations, OFF)
			expect(tips).to.equal(0)
			expect(patience).to.equal(0)
		end)

		it("follows Growth's review on #1369: no 24 h Garden, and one cheap 8 h build", function()
			local tubs = flags({ "builds", "buildCatalogue", "tubBuilds", "dirtLevels" })
			local garden = BuildRules.item("Garden", tubs)
			-- (issue 2400) decor only now: 6,000 coins and 4 h, with or without buildCatalogue
			expect(garden and garden.seconds).to.equal(4 * 3600)
			expect(garden and garden.price).to.equal(6000)
			local before = BuildRules.item("Garden", flags({ "tubBuilds", "dirtLevels" }))
			expect(before and before.seconds).to.equal(4 * 3600)
			expect(before and before.price).to.equal(6000)
			local tank = BuildRules.ITEMS.FishTank
			expect(tank.seconds >= 8 * 3600).to.equal(true)
			expect(tank.price <= 1000).to.equal(true)
		end)

		it("is never a builder board row", function()
			for _, id in BuildRules.boardOffered(ON) do
				expect(CatalogueRules.PERKS[id]).never.to.be.ok()
			end
		end)

		it("counts only the best Counter tier", function()
			local stations: { [string]: boolean } =
				{ Counter1 = true, Counter2 = true, Counter3 = true }
			local tips = CatalogueRules.perks(stations, all)
			expect(math.abs(tips - 0.06) < 1e-9).to.equal(true)
			local ids = CatalogueRules.counted(stations, all)
			expect(#ids).to.equal(1)
			expect(ids[1]).to.equal("Counter3")
		end)

		it("caps tips at 20% and heart bars at 30%", function()
			local stations: { [string]: boolean } = {}
			for id in CatalogueRules.PERKS do
				stations[id] = true
			end
			local tips, patience = BuildRules.cataloguePerks(stations, ON)
			expect(tips <= CatalogueRules.TIPS_CAP + 1e-9).to.equal(true)
			expect(patience <= CatalogueRules.PATIENCE_CAP + 1e-9).to.equal(true)
			-- every perk on: 8 + 1 + 2 + 3 = 14% tips, 15 + 10 = 25% longer bars, both under the caps
			expect(math.abs(tips - 0.14) < 1e-9).to.equal(true)
			expect(math.abs(patience - 0.25) < 1e-9).to.equal(true)
		end)

		it("places one piece per spot, and swaps the Counter tier in place", function()
			local placed = CatalogueRules.placements({ PottedPlants = true, Counter1 = true }, all)
			expect(#placed).to.equal(4)
			local later = CatalogueRules.placements({ Counter1 = true, Counter2 = true }, all)
			expect(#later).to.equal(1)
			expect(later[1].key).to.equal("Counter2_SpotCounterTier")
			expect(later[1].model).to.equal("CleanACat_Build_Counter2")
		end)

		it(
			"takes the wall counter's own tiers and spots with counterWall, and nothing else moves",
			function()
				local stations = { PottedPlants = true, Counter1 = true, Counter3 = true }
				local placed = CatalogueRules.placements(stations, all, nil, nil, true)
				local counters = 0
				for _, entry in placed do
					if entry.model == "CleanACat_Build_CounterWall3" then
						counters += 1
						expect(entry.spot).to.equal("SpotCounterWall3")
						expect(entry.key).to.equal("Counter3_SpotCounterWall3")
					else
						expect(entry.model).to.equal("CleanACat_Build_PottedPlant")
					end
				end
				expect(counters).to.equal(1)
				expect(#placed).to.equal(4)
				for id, place in CatalogueRules.WALL_PLACES do
					expect(CatalogueRules.PLACES[id]).to.be.ok()
					expect(place.model).never.to.equal(CatalogueRules.PLACES[id].model)
				end
			end
		)

		it("shows the Counter as one tier slot with its perk", function()
			local rows = BuildViewRules.builds({}, {}, 0, ON)
			local count = 0
			for _, row in rows do
				if string.sub(row.id, 1, 7) == "Counter" then
					count += 1
				end
			end
			expect(count).to.equal(1)
			local wood = find(rows, "Counter1")
			expect(wood.name).to.equal("Wood Counter")
			expect(wood.say).to.equal("300 coins · 5m · +2% tips")
			local built: { [string]: boolean } = { Counter1 = true }
			local next = find(BuildViewRules.builds({}, built, 0, ON), "Counter2")
			expect(next.name).to.equal("Counter upgrade")
			expect(next.say).to.equal("Tier 1 to 2 · 1500 coins · 30m · +4% tips")
		end)

		it("keeps the Spa Sign out until doorSign is on, then counts its best tier", function()
			local stations: { [string]: boolean } = { SpaSign1 = true, SpaSign2 = true }
			expect(BuildRules.catalogueRarer(stations, ON)).to.equal(0)
			expect(BuildRules.shown("SpaSign1", ON)).to.equal(false)
			expect(math.abs(BuildRules.catalogueRarer(stations, SIGN) - 0.1) < 1e-9).to.equal(true)
			stations.SpaSign3 = true
			expect(math.abs(BuildRules.catalogueRarer(stations, SIGN) - 0.15) < 1e-9).to.equal(true)
			expect(BuildRules.catalogueRarer(stations, SIGN) <= CatalogueRules.RARER_CAP + 1e-9).to.equal(
				true
			)
			local placed = CatalogueRules.placements(stations, function(id: string): boolean
				return BuildRules.shown(id, SIGN)
			end)
			expect(#placed).to.equal(1)
			expect(placed[1].model).to.equal("CleanACat_Build_SpaSign3")
			expect(placed[1].spot).to.equal("SpotDoorSign")
		end)

		it("shows the Spa Sign as one tier slot", function()
			local wood = find(BuildViewRules.builds({}, {}, 0, SIGN), "SpaSign1")
			expect(wood.name).to.equal("Wood Spa Sign")
			expect(wood.say).to.equal("800 coins · 10m · A few more rare cats")
			local neon = find(BuildViewRules.builds({}, { SpaSign1 = true }, 0, SIGN), "SpaSign2")
			expect(neon.name).to.equal("Spa Sign upgrade")
			expect(neon.say).to.equal("Tier 1 to 2 · 4000 coins · 2h · More rare cats")
		end)

		it(
			"moves the Sign's share of each rarity one up, and the board shows what is rolled",
			function()
				local base = CatRules.chancesAt(1)
				expect(CatRules.chancesAt(1, 0)).to.equal(base)
				expect(CatRules.chancesAt(1, nil)).to.equal(base)
				expect(CatRules.shifted(base, -1)).to.equal(base)
				expect(CatRules.shifted(base, 0 / 0)).to.equal(base)
				for tier = 1, #CatRules.TIERS do
					for _, share in { 0.05, 0.1, 0.15 } do
						local moved = CatRules.chancesAt(tier, share)
						local was = CatRules.chancesAt(tier)
						local total = 0
						for _, rarity in CatRules.RARITIES do
							total += moved[rarity]
							expect(moved[rarity] >= 0).to.equal(true)
						end
						expect(math.abs(total - 100) < 1e-6).to.equal(true)
						expect(moved.Common < was.Common).to.equal(true)
						expect(moved.Legendary > was.Legendary).to.equal(true)
						for _, line in CatRules.boardLines(tier, share) do
							expect(line.percent).to.equal(moved[line.rarity])
						end
					end
				end
				-- tier 1 at 5%: 3 of Common's 60 move to Uncommon, 1.3 of Uncommon's 25 to Rare, and so on
				local five = CatRules.chancesAt(1, 0.05)
				expect(five.Common).to.equal(57)
				expect(math.abs(five.Uncommon - 26.7) < 1e-9).to.equal(true)
				expect(math.abs(five.Legendary - 0.7) < 1e-9).to.equal(true)
			end
		)

		it("rolls with the Sign's chances, and the first customer stays common", function()
			local function seq(values: { number }): () -> number
				local at = 0
				return function(): number
					at += 1
					return values[at] or 0
				end
			end
			-- 58 of 100: Common without the Sign (under 60), Uncommon with it (over 57)
			local plain = CatRules.roll(seq({ 0.58, 0 }), false, 1)
			local signed = CatRules.roll(seq({ 0.58, 0 }), false, 1, 0.05)
			expect(CatRules.rarityOf(plain)).to.equal("Common")
			expect(CatRules.rarityOf(signed)).to.equal("Uncommon")
			local first = CatRules.roll(seq({ 0.99, 0 }), true, 3, 0.15)
			expect(CatRules.rarityOf(first)).to.equal("Common")
		end)

		it("speeds the hand rinse with the best Rinser built, only while rinser is on", function()
			local stations: { [string]: boolean } =
				{ Rinser1 = true, Rinser2 = true, Rinser3 = true }
			expect(BuildRules.catalogueSpeed(stations, ON)).to.equal(0)
			expect(math.abs(BuildRules.catalogueSpeed(stations, RINSE) - 0.2) < 1e-9).to.equal(true)
			stations.Rinser4 = true
			local most = BuildRules.catalogueSpeed(stations, RINSE)
			expect(math.abs(most - 0.3) < 1e-9).to.equal(true)
			expect(most <= CatalogueRules.SPEED_CAP + 1e-9).to.equal(true)
		end)

		it(
			"keeps the walls plain with plainWalls on: the wallpaper counts but draws nothing (issue 2573)",
			function()
				expect(CatalogueRules.plainHides("BubbleWallpaper", true)).to.equal(true)
				expect(CatalogueRules.plainHides("BubbleWallpaper", false)).to.equal(false)
				expect(CatalogueRules.plainHides("Chandelier", true)).to.equal(false)
				expect(LiveFlags.OFF_BY_DEFAULT[CatalogueRules.PLAIN_FLAG]).to.equal(true)
				local function shown(id: string): boolean
					return BuildRules.shown(id, ON)
				end
				expect(#CatalogueRules.placements({ BubbleWallpaper = true }, shown)).to.equal(1)
				local placed = CatalogueRules.placements(
					{ BubbleWallpaper = true },
					shown,
					nil,
					function(id: string): boolean
						return CatalogueRules.plainHides(id, true)
					end
				)
				expect(#placed).to.equal(0)
			end
		)

		it("draws the walk-in room's own wallpaper on walk-in plots (issue 2538)", function()
			local paper = "CleanACat_Build_BubbleWallpaper"
			expect(CatalogueRules.modelFor(paper, false)).to.equal(paper)
			expect(CatalogueRules.modelFor(paper, true)).to.equal(paper .. "_Inside")
			expect(CatalogueRules.modelFor("CleanACat_Build_Rug", true)).to.equal(
				"CleanACat_Build_Rug"
			)
		end)

		it("stands a Rinser on each built tub only, as the tub stands", function()
			local function shown(id: string): boolean
				return BuildRules.shown(id, RINSE)
			end
			local one = CatalogueRules.placements({ Rinser3 = true }, shown)
			expect(#one).to.equal(1)
			expect(one[1].spot).to.equal("SpotTub")
			expect(one[1].tub).to.equal(true)
			expect(one[1].model).to.equal("CleanACat_Build_Rinser3")
			-- (issue 2538) the hose draws nothing on the rim; its perk stays
			expect(#CatalogueRules.placements({ Rinser2 = true }, shown)).to.equal(0)
			local three = CatalogueRules.placements(
				{ Rinser3 = true, SecondTub = true, FourthTub = true },
				shown
			)
			expect(#three).to.equal(3)
			local spots: { [string]: boolean } = {}
			for _, placed in three do
				spots[placed.spot] = true
			end
			expect(spots.SpotStation2).to.equal(true)
			expect(spots.SpotStation3).to.equal(nil)
			expect(spots.SpotStation4).to.equal(true)
		end)

		it("hangs no Rinser where the plot draws no tub (spaTidy, issue 1933)", function()
			local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)
			local function shown(id: string): boolean
				return BuildRules.shown(id, RINSE)
			end
			local stations = { Rinser1 = true, SecondTub = true, ThirdTub = true, FourthTub = true }
			local function stands(tidy: boolean): (string) -> boolean
				return function(station: string): boolean
					return not SpaLayout.tidyHides(station, tidy)
				end
			end
			-- spaTidy on: the extra tubs draw nothing, so the jug is on the first tub only
			local tidy = CatalogueRules.placements(stations, shown, stands(true))
			expect(#tidy).to.equal(1)
			expect(tidy[1].spot).to.equal("SpotTub")
			-- off: a jug on every built tub, as before
			expect(#CatalogueRules.placements(stations, shown, stands(false))).to.equal(4)
			expect(#CatalogueRules.placements(stations, shown)).to.equal(4)
			-- every spot a tub's piece can stand on is the first tub's or one that needs a station
			for _, place in CatalogueRules.PLACES do
				if place.tub then
					for _, spot in place.spots do
						expect(spot == "SpotTub" or (place.needs :: any)[spot] ~= nil).to.equal(
							true
						)
					end
				end
			end
		end)

		it("shows the Rinser as one tier slot", function()
			local jug = find(BuildViewRules.builds({}, {}, 0, RINSE), "Rinser1")
			expect(jug.name).to.equal("Hand Jug")
			expect(jug.say).to.equal("200 coins · 10s · Rinse 5% faster")
			local hose = find(BuildViewRules.builds({}, { Rinser1 = true }, 0, RINSE), "Rinser2")
			expect(hose.name).to.equal("Rinser upgrade")
			expect(hose.say).to.equal("Tier 1 to 2 · 900 coins · 5m · Rinse 10% faster")
		end)

		it("adds the Towel Rack's tips on a wet cat only, inside the tips cap", function()
			local stations: { [string]: boolean } = { TowelRack = true }
			local dry = BuildRules.cataloguePerks(stations, PERKS, { wet = false })
			local wet = BuildRules.cataloguePerks(stations, PERKS, { wet = true })
			expect(dry).to.equal(0)
			expect(math.abs(wet - 0.1) < 1e-9).to.equal(true)
			expect(BuildRules.cataloguePerks(stations, ON, { wet = true })).to.equal(0)
			stations.Counter4 = true
			stations.Chandelier = true
			stations.BubbleWallpaper = true
			stations.PottedPlants = true
			local most = BuildRules.cataloguePerks(stations, PERKS, { wet = true })
			expect(math.abs(most - CatalogueRules.TIPS_CAP) < 1e-9).to.equal(true) -- 14% + 10%, capped at 20%
		end)

		it("adds the Grooming Room's coins on Rare and rarer cats only", function()
			local stations: { [string]: boolean } = { GroomingRoom = true }
			expect(BuildRules.cataloguePay(stations, PERKS, "Common")).to.equal(0)
			expect(BuildRules.cataloguePay(stations, PERKS, "Uncommon")).to.equal(0)
			expect(BuildRules.cataloguePay(stations, PERKS, nil)).to.equal(0)
			for _, rarity in { "Rare", "Epic", "Legendary", "Special" } do
				expect(math.abs(BuildRules.cataloguePay(stations, PERKS, rarity) - 0.15) < 1e-9).to.equal(
					true
				)
			end
			expect(BuildRules.cataloguePay(stations, ON, "Rare")).to.equal(0)
			local placed = CatalogueRules.placements(stations, function(id: string): boolean
				return BuildRules.shown(id, PERKS)
			end)
			expect(#placed).to.equal(1)
			expect(placed[1].spot).to.equal("SpotGrooming")
		end)

		it("brings customers a second sooner and longer bars with the Cafe Corner", function()
			local stations: { [string]: boolean } = { CafeCorner = true }
			expect(BuildRules.refillSeconds(stations, ON)).to.equal(BuildRules.REFILL_START)
			expect(BuildRules.refillSeconds(stations, PERKS)).to.equal(BuildRules.REFILL_START - 1)
			local _, patience = BuildRules.cataloguePerks(stations, PERKS)
			expect(math.abs(patience - 0.1) < 1e-9).to.equal(true)
			stations.FrontGarden = true
			stations.FishTank = true
			local _, most = BuildRules.cataloguePerks(stations, PERKS)
			expect(math.abs(most - CatalogueRules.PATIENCE_CAP) < 1e-9).to.equal(true) -- 15 + 10 + 10, capped at 30
		end)

		it(
			"keeps the Garden, decor since the tip jar went, under the Cat Cafe Corner's price (issue 2400)",
			function()
				expect(BuildRules.ITEMS.Garden.price < BuildRules.ITEMS.CafeCorner.price).to.equal(
					true
				)
			end
		)

		-- (issue 2834, Derek 2026-12-10: "can remove sun deck from game not needed") the Rooftop Sun Deck is gone. A
		-- save that built it, is building it or has it waiting for a tap still loads: the id is ignored, the other
		-- builds and their perks stay, and a running one is a stranger that frees the builder.
		it("loads a save that built the removed Rooftop Sun Deck", function()
			local gone = "SunDeck"
			expect(BuildRules.ITEMS[gone]).to.equal(nil)
			expect(table.find(BuildRules.IDS, gone)).to.equal(nil)
			expect(CatalogueRules.PERKS[gone]).to.equal(nil)
			expect(CatalogueRules.PLACES[gone]).to.equal(nil)
			local all = flags({
				"builds",
				"buildCatalogue",
				"tierSlots",
				"towelRack",
				"groomingRoom",
				"cafeCorner",
				"buildPark",
				"bigSteps",
			})
			local stations = { [gone] = true, CafeCorner = true, Counter2 = true }
			local without = { CafeCorner = true, Counter2 = true }
			expect(BuildRules.refillSeconds(stations, all)).to.equal(
				BuildRules.refillSeconds(without, all)
			)
			local tips, patience = BuildRules.cataloguePerks(stations, all)
			local tipsWithout, patienceWithout = BuildRules.cataloguePerks(without, all)
			expect(tips).to.equal(tipsWithout)
			expect(patience).to.equal(patienceWithout)
			expect(table.find(
				CatalogueRules.counted(stations, function(): boolean
					return true
				end),
				gone
			)).to.equal(nil)
			local coins = BuildRules.oldRefund(stations, {}, all)
			expect(coins).to.equal(BuildRules.oldRefund(without, {}, all))
			expect(BuildViewRules.oldBuilds(stations, all)).to.equal(
				BuildViewRules.oldBuilds(without, all)
			)
			for _, row in BuildViewRules.builds({}, stations, 0, all) do
				expect(row.id ~= gone).to.equal(true)
			end
			-- a Sun Deck still building: dropped from the builds, kept aside as a stranger, the room slot free
			local running = { item = gone, endsAt = 100 }
			expect(BuildRules.cleanBuilds({ room = running }).room).to.equal(nil)
			expect(BuildRules.isStranger("room", running)).to.equal(true)
			local ok = BuildRules.canStart(
				{ coins = 1e6, stations = stations, builds = {} },
				"Counter3",
				all
			)
			expect(ok).to.equal(true)
			-- a finished one waiting for a tap
			expect(BuildReadyRules.clean({ [gone] = 50, Counter1 = 40 })[gone]).to.equal(nil)
			expect(BuildReadyRules.clean({ [gone] = 50, Counter1 = 40 }).Counter1).to.equal(40)
		end)

		it("says what a decor build adds", function()
			local rug = find(BuildViewRules.builds({}, {}, 0, ON), "RugSet")
			expect(rug.say).to.equal("400 coins · 10m · Looks nice")
			expect(rug.icon).to.equal("ShopBuildRugSet")
		end)
	end)

	describe("CatalogueRules.pieceOf (issue 2506)", function()
		it("finds a catalogue build's placed model by its <id>_<spot> name", function()
			local key = CatalogueRules.placements({ WaitSeats1 = true }, function()
				return true
			end)[1].key
			expect(CatalogueRules.pieceOf("WaitSeats1", { "Rug_SpotA", key })).to.equal(key)
		end)

		it("never takes another tier, and picks the same spot on every device", function()
			local names = { "Counter10_SpotB", "Counter1_SpotZ", "Counter1_SpotA" }
			expect(CatalogueRules.pieceOf("Counter1", names)).to.equal("Counter1_SpotA")
			expect(CatalogueRules.pieceOf("Counter2", { "Counter1_SpotCounterTier" })).to.equal(nil)
			expect(CatalogueRules.pieceOf("Counter1", {})).to.equal(nil)
		end)
	end)
end
