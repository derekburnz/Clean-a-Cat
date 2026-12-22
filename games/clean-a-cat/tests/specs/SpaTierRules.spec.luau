--!strict
-- Switch spaTiers (issue 1989): the spa grows in tiers. Design-Agent's numbers on the issue, 2026-12-07.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	-- dev's game as the tiers find it: tubs, the catalogue with its sign, rinser and seats, the lines
	local GAME = {
		"builds",
		"tubBuilds",
		"dirtLevels",
		"buildCatalogue",
		"tierSlots",
		"doorSign",
		"rinser",
		"waitSeats",
		"catHotel",
		"expansionDoor",
		BuildLineRules.FLAG,
	}
	local LINES = flags(GAME)
	local withTiers = table.clone(GAME)
	table.insert(withTiers, SpaTierRules.FLAG)
	local TIERS = flags(withTiers)
	local function all(_id: string): boolean
		return true
	end
	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row?
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		return nil
	end
	local function state(coins: number, built: { string }): BuildRules.State
		local stations: { [string]: boolean } = {}
		for _, id in built do
			stations[id] = true
		end
		return { coins = coins, stations = stations, builds = {} }
	end
	local SECTION_ONE = { "SecondTub", "Counter1", "WaitSeats1" }

	describe("SpaTierRules", function()
		it("is a switch that is off by default", function()
			expect(table.find(LiveFlags.KEYS, SpaTierRules.FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[SpaTierRules.FLAG]).to.equal(true)
		end)

		it("has Design-Agent's two tier ups", function()
			expect(#SpaTierRules.TIERS).to.equal(2)
			expect(SpaTierRules.MAX).to.equal(3)
			local two, three = SpaTierRules.TIERS[1], SpaTierRules.TIERS[2]
			expect(two.id).to.equal("SpaTier2")
			expect(table.concat(two.needs, ",")).to.equal("SecondTub,Counter1,WaitSeats1")
			expect(two.price).to.equal(2500)
			expect(two.seconds).to.equal(5 * 60)
			expect(three.id).to.equal("SpaTier3")
			expect(table.concat(three.needs, ",")).to.equal(
				"ThirdTub,Counter2,WaitSeats2,BrushTable"
			)
			expect(three.price).to.equal(20000)
			expect(three.seconds).to.equal(3600)
			for _, up in SpaTierRules.TIERS do
				local item = BuildRules.ITEMS[up.id]
				expect(item.price).to.equal(up.price)
				expect(item.seconds).to.equal(up.seconds)
				expect(table.find(BuildRules.IDS, up.id) ~= nil).to.equal(true)
				for _, need in up.needs do
					expect(BuildRules.ITEMS[need] ~= nil).to.equal(true)
				end
			end
		end)

		it("reads the tier from the tier ups built, in order", function()
			expect(SpaTierRules.tier({})).to.equal(1)
			expect(SpaTierRules.tier({ SecondTub = true, ThirdTub = true })).to.equal(1)
			expect(SpaTierRules.tier({ SpaTier2 = true })).to.equal(2)
			expect(SpaTierRules.tier({ SpaTier2 = true, SpaTier3 = true })).to.equal(3)
			expect(SpaTierRules.tier({ SpaTier3 = true })).to.equal(1) -- a tier never skips
			expect((SpaTierRules.next(1) :: SpaTierRules.Tier).id).to.equal("SpaTier2")
			expect((SpaTierRules.next(2) :: SpaTierRules.Tier).id).to.equal("SpaTier3")
			expect(SpaTierRules.next(3)).to.equal(nil)
		end)

		it("puts every build in a section", function()
			local want: { [string]: number } = {
				SpaTier2 = 1,
				SecondTub = 1,
				Counter1 = 1,
				WaitSeats1 = 1,
				SpaTier3 = 2,
				ThirdTub = 2,
				Counter2 = 2,
				WaitSeats2 = 2,
				BrushTable = 2,
				Dryer = 2,
				Rinser1 = 2,
				Rinser2 = 2,
				SpaSign1 = 2,
				SpaSign2 = 2,
				PottedPlants = 2,
				RugSet = 2,
				FourthTub = 3,
				Counter3 = 3,
				Counter4 = 3,
				WaitSeats3 = 3,
				Rinser3 = 3,
				Rinser4 = 3,
				SpaSign3 = 3,
				BubbleWallpaper = 3,
				FishTank = 3,
				Chandelier = 3,
				CatHotel = 2, -- Design-Agent: part of the launch loop, so not behind tier 3
				Garden = 3,
				VipRoom = 1,
				HotelRoom3 = 1, -- it needs the Cat Hotel, which is tier 2's
			}
			for id, tier in want do
				expect(`{id} {SpaTierRules.opensAt(id)}`).to.equal(`{id} {tier}`)
			end
			-- no build waits for a tier that does not exist
			for _, id in BuildRules.IDS do
				local tier = SpaTierRules.opensAt(id)
				expect(tier >= 1 and tier <= SpaTierRules.MAX).to.equal(true)
			end
		end)

		it("lists what a tier up still waits for, skipping what is not in the game", function()
			local two = SpaTierRules.TIERS[1]
			expect(table.concat(SpaTierRules.missing(two, {}, all), ",")).to.equal(
				"SecondTub,Counter1,WaitSeats1"
			)
			expect(table.concat(SpaTierRules.missing(two, { Counter1 = true }, all), ",")).to.equal(
				"SecondTub,WaitSeats1"
			)
			local function noSeats(id: string): boolean
				return id ~= "WaitSeats1"
			end
			expect(table.concat(SpaTierRules.missing(two, { SecondTub = true }, noSeats), ",")).to.equal(
				"Counter1"
			)
		end)

		it("reads the tiers a show piece stands at from its name", function()
			local function tiers(name: string): string
				local first, last = SpaTierRules.showTiers(name)
				return `{first},{last}`
			end
			expect(tiers("CleanACat_Area_SpaPlotInside_Show_Tier2_Floor_Decor")).to.equal("2,inf")
			expect(tiers("CleanACat_Area_SpaPlot_Show_Tier3_Walls_WallArt")).to.equal("3,inf")
			expect(tiers("CleanACat_Area_SpaPlot_Show_TierOnly1_Front")).to.equal("1,1")
			expect(tiers("CleanACat_Area_SpaPlot_Show_TierOnly2_Front")).to.equal("2,2")
			expect(tiers("CleanACat_Area_SpaPlot_Decor")).to.equal("nil,nil")
			expect(tiers("CleanACat_Area_SpaPlot_Show_Tier0_X")).to.equal("nil,nil")
			expect(tiers("CleanACat_Area_SpaPlot_Show_TierX_Y")).to.equal("nil,nil")
			-- from its tier on
			expect(SpaTierRules.pieceShown(2, math.huge, 1)).to.equal(false)
			expect(SpaTierRules.pieceShown(2, math.huge, 2)).to.equal(true)
			expect(SpaTierRules.pieceShown(2, math.huge, 3)).to.equal(true)
			expect(SpaTierRules.pieceShown(3, math.huge, 2)).to.equal(false)
			-- at one tier alone
			expect(SpaTierRules.pieceShown(1, 1, 1)).to.equal(true)
			expect(SpaTierRules.pieceShown(1, 1, 2)).to.equal(false)
			expect(SpaTierRules.pieceShown(2, 2, 1)).to.equal(false)
			expect(SpaTierRules.pieceShown(2, 2, 2)).to.equal(true)
			expect(SpaTierRules.pieceShown(2, 2, 3)).to.equal(false)
			-- no tier to go by: everything stands
			expect(SpaTierRules.pieceShown(3, math.huge, nil)).to.equal(true)
			expect(SpaTierRules.pieceShown(3, 3, 0 / 0)).to.equal(true)
		end)
	end)

	describe("the builds with spaTiers", function()
		it("offers no tier up with the switch off, or without the lines or the tubs", function()
			local offered = BuildRules.offered(LINES)
			expect(table.find(offered, "SpaTier2")).to.equal(nil)
			expect(table.find(offered, "SpaTier3")).to.equal(nil)
			local noLines = flags({ "builds", "tubBuilds", "dirtLevels", SpaTierRules.FLAG })
			expect(table.find(BuildRules.offered(noLines), "SpaTier2")).to.equal(nil)
			local noTubs = flags({ "builds", BuildLineRules.FLAG, SpaTierRules.FLAG })
			expect(table.find(BuildRules.offered(noTubs), "SpaTier2")).to.equal(nil)
			expect(table.find(BuildRules.offered(noTubs), "SpaTier3")).to.equal(nil)
			local on = BuildRules.offered(TIERS)
			expect(table.find(on, "SpaTier2") ~= nil).to.equal(true)
			expect(table.find(on, "SpaTier3") ~= nil).to.equal(true)
			-- never a row on the builder board
			expect(table.find(BuildRules.boardOffered(TIERS), "SpaTier2")).to.equal(nil)
		end)

		it("leaves every item as it was with the switch off", function()
			for _, id in BuildRules.IDS do
				local item = BuildRules.item(id, LINES) :: BuildRules.Item
				expect(item.tier).to.equal(nil)
			end
			expect((BuildRules.item("Rinser1", LINES) :: BuildRules.Item).requires).to.equal(
				"SecondTub"
			)
		end)

		it("starts a tier up only with every need built, the coins and the tier before", function()
			local ok, why = BuildRules.canStart(state(99999, {}), "SpaTier2", TIERS)
			expect(ok).to.equal(false)
			expect(why).to.equal("Build the Second Tub first")
			ok, why =
				BuildRules.canStart(state(99999, { "SecondTub", "Counter1" }), "SpaTier2", TIERS)
			expect(ok).to.equal(false)
			expect(type(why)).to.equal("string")
			ok, why = BuildRules.canStart(state(2499, SECTION_ONE), "SpaTier2", TIERS)
			expect(ok).to.equal(false)
			expect(why).to.equal("Needs 2500 coins")
			local s = state(2500, SECTION_ONE)
			expect(BuildRules.canStart(s, "SpaTier2", TIERS)).to.equal(true)
			expect(BuildRules.start(s, "SpaTier2", 1000, TIERS)).to.equal(2500)
			expect(s.coins).to.equal(0)
			-- (spaTiersFree, issue 3420) the tier ups cost nothing, and every piece must still be built
			local freeFlags = table.clone(withTiers)
			table.insert(freeFlags, SpaTierRules.FREE_FLAG)
			local FREE = flags(freeFlags)
			local broke = state(0, SECTION_ONE)
			expect(BuildRules.canStart(broke, "SpaTier2", FREE)).to.equal(true)
			expect(BuildRules.start(broke, "SpaTier2", 1000, FREE)).to.equal(0)
			expect(broke.builds.room.item).to.equal("SpaTier2")
			local missing = state(0, { "SecondTub", "Counter1" })
			expect((BuildRules.canStart(missing, "SpaTier2", FREE))).to.equal(false)
			expect((BuildRules.item("SpaTier3", FREE) :: any).price).to.equal(0)
			expect((BuildRules.item("SpaTier3", TIERS) :: any).price).to.equal(20000)
			expect(s.builds.room.endsAt).to.equal(1000 + 5 * 60)
			expect(table.concat(BuildRules.finish(s, 1000 + 5 * 60), ",")).to.equal("SpaTier2")
			expect(SpaTierRules.tier(s.stations)).to.equal(2)
			-- tier 3 needs tier 2 built, whatever else stands
			local skip = state(
				99999,
				{ "SecondTub", "ThirdTub", "Counter1", "Counter2", "WaitSeats1", "WaitSeats2" }
			)
			ok = BuildRules.canStart(skip, "SpaTier3", TIERS)
			expect(ok).to.equal(false)
		end)

		it("keeps of a tier up's needs only the builds in the game", function()
			-- dev has dirtLevels and tubBuilds on, so the Brush Table is not a build there
			local three = BuildRules.item("SpaTier3", TIERS) :: BuildRules.Item
			expect(table.concat(three.needs or {}, ",")).to.equal("ThirdTub,Counter2,WaitSeats2")
			expect(three.requires).to.equal("SpaTier2")
			local noSeats = table.clone(withTiers)
			table.remove(noSeats, table.find(noSeats, "waitSeats") :: number)
			local two = BuildRules.item("SpaTier2", flags(noSeats)) :: BuildRules.Item
			expect(table.concat(two.needs or {}, ",")).to.equal("SecondTub,Counter1")
		end)

		it("refuses a later section's build until the spa has its tier", function()
			-- with the lines alone the Third Tub needs only the Second Tub
			local built = { "SecondTub", "Counter1", "WaitSeats1" }
			expect(BuildRules.canStart(state(99999, built), "ThirdTub", LINES)).to.equal(true)
			local ok, why = BuildRules.canStart(state(99999, built), "ThirdTub", TIERS)
			expect(ok).to.equal(false)
			expect(why).to.equal("Reach Spa Tier 2 first")
			ok = BuildRules.canStart(state(99999, built), "Rinser1", TIERS)
			expect(ok).to.equal(false)
			table.insert(built, "SpaTier2")
			expect(BuildRules.canStart(state(99999, built), "ThirdTub", TIERS)).to.equal(true)
			expect(BuildRules.canStart(state(99999, built), "Rinser1", TIERS)).to.equal(true)
			-- section 1 never waits for a tier, and a row opens with the tier, not behind another line's build
			expect(BuildRules.canStart(state(99999, {}), "SecondTub", TIERS)).to.equal(true)
			expect(BuildRules.canStart(state(99999, {}), "Counter1", TIERS)).to.equal(true)
			expect((BuildRules.item("Rinser1", TIERS) :: BuildRules.Item).requires).to.equal(nil)
			expect((BuildRules.item("Rinser1", TIERS) :: BuildRules.Item).tier).to.equal(2)
			expect((BuildRules.item("Rinser2", TIERS) :: BuildRules.Item).requires).to.equal(
				"Rinser1"
			)
			-- a room keeps its tub and waits for its tier too
			local hotel = BuildRules.item("CatHotel", TIERS) :: BuildRules.Item
			expect(hotel.requires).to.equal("ThirdTub")
			expect(hotel.tier).to.equal(2)
			local garden = BuildRules.item("Garden", TIERS) :: BuildRules.Item
			expect(garden.requires).to.equal("FourthTub")
			expect(garden.tier).to.equal(3)
		end)

		it("opens the Cat Hotel with Spa Level 2 alone under hotelEarly (issue 4000)", function()
			expect(table.find(LiveFlags.KEYS, BuildLineRules.EARLY_FLAG) ~= nil).to.equal(true)
			expect(LiveFlags.OFF_BY_DEFAULT[BuildLineRules.EARLY_FLAG]).to.equal(true)
			local earlyFlags = table.clone(withTiers)
			table.insert(earlyFlags, BuildLineRules.EARLY_FLAG)
			local EARLY = flags(earlyFlags)
			-- Spa Level 1 still refuses it
			local ok, why = BuildRules.canStart(state(99999, SECTION_ONE), "CatHotel", EARLY)
			expect(ok).to.equal(false)
			expect(why).to.equal("Reach Spa Tier 2 first")
			-- Spa Level 2 with no Third Tub: off waits for the tub, on starts and takes the same price
			local two = table.clone(SECTION_ONE)
			table.insert(two, "SpaTier2")
			expect((BuildRules.canStart(state(99999, two), "CatHotel", TIERS))).to.equal(false)
			local s = state(1500, two)
			expect(BuildRules.start(s, "CatHotel", 1000, EARLY)).to.equal(1500)
			expect(s.coins).to.equal(0)
			expect(s.builds.room.endsAt).to.equal(1000 + 20 * 60)
			expect((BuildRules.canStart(state(1499, two), "CatHotel", EARLY))).to.equal(false)
			-- the window agrees with the server
			local row = find(
				BuildViewRules.builds({}, state(0, two).stations, 0, EARLY),
				"CatHotel"
			) :: BuildViewRules.Row
			expect(row.state).to.equal("buy")
			expect(row.price).to.equal(1500)
			expect(row.lockIcon).to.equal(nil)
			-- the Garden keeps its tub, the rooms the hotel, and with no tiers the hotel keeps its tub
			local garden = BuildRules.item("Garden", EARLY) :: BuildRules.Item
			expect(garden.requires).to.equal("FourthTub")
			expect(garden.tier).to.equal(3)
			local room = BuildRules.item("HotelRoom3", EARLY) :: BuildRules.Item
			expect(room.requires).to.equal("CatHotel")
			local linesEarly = table.clone(GAME)
			table.insert(linesEarly, BuildLineRules.EARLY_FLAG)
			local tubbed = BuildRules.item("CatHotel", flags(linesEarly)) :: BuildRules.Item
			expect(tubbed.requires).to.equal("ThirdTub")
		end)
	end)

	describe("the Build window with spaTiers", function()
		local function rows(built: { string }): { BuildViewRules.Row }
			return BuildViewRules.builds({}, state(0, built).stations, 0, TIERS)
		end

		it("shows no tier row and no tier lock with the switch off", function()
			for _, row in BuildViewRules.builds({}, {}, 0, LINES) do
				expect(row.tier).to.equal(nil)
				expect(row.lockTier).to.equal(nil)
				expect(row.lockIcons).to.equal(nil)
			end
		end)

		it(
			"leads with one tier row: the next tier up, locked with the pictures it waits for",
			function()
				local list = rows({})
				expect(list[1].id).to.equal("SpaTier2")
				expect(find(list, "SpaTier3")).to.equal(nil)
				local two = list[1]
				expect(two.tier).to.equal(2)
				expect(two.state).to.equal("locked")
				expect(two.say).to.equal("")
				expect(table.concat(two.lockIcons or {}, ",")).to.equal(
					"ShopBuildSecondTub,ShopBuildCounter1,ShopBuildWaitSeats1"
				)
				expect(two.pips).to.equal(0)
				expect(two.pipsOf).to.equal(3)
				two = find(rows({ "SecondTub", "WaitSeats1" }), "SpaTier2") :: BuildViewRules.Row
				expect(table.concat(two.lockIcons or {}, ",")).to.equal("ShopBuildCounter1")
				expect(two.pips).to.equal(2)
				-- every need built: a buy row with its price
				two = find(rows(SECTION_ONE), "SpaTier2") :: BuildViewRules.Row
				expect(two.state).to.equal("buy")
				expect(two.price).to.equal(2500)
				expect(two.lockIcons).to.equal(nil)
				expect(two.pips).to.equal(3)
			end
		)

		it("moves on to the next tier up and ends on the last one built", function()
			local built = table.clone(SECTION_ONE)
			table.insert(built, "SpaTier2")
			local list = rows(built)
			expect(find(list, "SpaTier2")).to.equal(nil)
			local three = find(list, "SpaTier3") :: BuildViewRules.Row
			expect(three.tier).to.equal(3)
			expect(three.state).to.equal("locked")
			expect(#(three.lockIcons or {}) <= BuildViewRules.LOCK_ICONS).to.equal(true)
			for _, id in { "ThirdTub", "Counter2", "WaitSeats2", "SpaTier3" } do
				table.insert(built, id)
			end
			list = rows(built)
			expect(find(list, "SpaTier2")).to.equal(nil)
			expect((find(list, "SpaTier3") :: BuildViewRules.Row).state).to.equal("done")
		end)

		it(
			"locks a later section's row behind its tier's badge, not another build's picture",
			function()
				local list = rows({})
				local rinser = find(list, "Rinser1") :: BuildViewRules.Row
				expect(rinser.state).to.equal("locked")
				expect(rinser.lockTier).to.equal(2)
				expect(rinser.lockIcon).to.equal(nil)
				expect(rinser.say).to.equal("")
				local hotel = find(list, "CatHotel") :: BuildViewRules.Row
				expect(hotel.lockTier).to.equal(2)
				expect((find(list, "Garden") :: BuildViewRules.Row).lockTier).to.equal(3)
				-- section 1's rows are open
				for _, id in SECTION_ONE do
					local row = find(list, id) :: BuildViewRules.Row
					expect(row.state).to.equal("buy")
					expect(row.lockTier).to.equal(nil)
				end
				-- the tubs' row after the Second Tub waits for tier 2
				list = rows({ "SecondTub" })
				local tubs = find(list, "ThirdTub") :: BuildViewRules.Row
				expect(tubs.state).to.equal("locked")
				expect(tubs.lockTier).to.equal(2)
				-- with the tier the row opens
				local built = table.clone(SECTION_ONE)
				table.insert(built, "SpaTier2")
				list = rows(built)
				expect((find(list, "ThirdTub") :: BuildViewRules.Row).state).to.equal("buy")
				expect((find(list, "Rinser1") :: BuildViewRules.Row).state).to.equal("buy")
				-- the Cat Hotel has its tier now and waits for its tub: a lock and the tub's picture, as before
				hotel = find(list, "CatHotel") :: BuildViewRules.Row
				expect(hotel.state).to.equal("locked")
				expect(hotel.lockTier).to.equal(nil)
				expect(hotel.lockIcon).to.equal("ShopBuildThirdTub")
				expect((find(list, "Garden") :: BuildViewRules.Row).lockTier).to.equal(3)
			end
		)

		it("redraws when a tier lock or a tier up's pictures change", function()
			local a = rows({})
			expect(BuildViewRules.sameShape(a, rows({}))).to.equal(true)
			expect(BuildViewRules.sameShape(a, rows({ "Counter1" }))).to.equal(false)
		end)
	end)
end
