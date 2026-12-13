--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
	local BuildRules = require(Shared:WaitForChild("BuildRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local CatalogueRules = require(Shared:WaitForChild("CatalogueRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	-- dev's game as the lines find it: tubs, the catalogue with its sign and rinser, one row a chain
	local GAME = {
		"builds",
		"tubBuilds",
		"dirtLevels",
		"buildCatalogue",
		"tierSlots",
		"doorSign",
		"rinser",
		"towelRack",
		"groomingRoom",
		"cafeCorner",
		"catHotel",
		"expansionDoor",
	}
	local OFF = flags(GAME)
	local withLines = table.clone(GAME)
	table.insert(withLines, BuildLineRules.FLAG)
	local ON = flags(withLines)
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

	describe("BuildLineRules (switch buildLines, issue 1864)", function()
		it("is off by default", function()
			expect(BuildLineRules.FLAG).to.equal("buildLines")
			expect(LiveFlags.OFF_BY_DEFAULT[BuildLineRules.FLAG]).to.equal(true)
		end)

		it("puts a build on one line at most, and never parks a build that is on a line", function()
			local seen: { [string]: string } = {}
			for _, line in BuildLineRules.LINES do
				expect(#line.ids >= 2).to.equal(true)
				for step, id in line.ids do
					expect(seen[id]).to.equal(nil)
					seen[id] = line.key
					expect(BuildLineRules.parked(id)).to.equal(false)
					local found, at = BuildLineRules.lineOf(id)
					expect(found).to.equal(line)
					expect(at).to.equal(step)
				end
			end
			expect(BuildLineRules.lineOf("CatHotel")).to.equal(nil)
			for id in BuildLineRules.PARKED do
				expect(BuildRules.ITEMS[id]).to.be.ok()
			end
			for id, tub in BuildLineRules.ROOMS do
				expect(BuildRules.ITEMS[id]).to.be.ok()
				expect(table.find(BuildRules.TUBS, tub)).to.be.ok()
			end
		end)

		it("holds a step's time to its place on its line, so the first builds are quick", function()
			expect(BuildLineRules.seconds("SecondTub", 15)).to.equal(15)
			expect(BuildLineRules.seconds("ThirdTub", 30 * 60)).to.equal(5 * 60)
			expect(BuildLineRules.seconds("FourthTub", 4 * 3600)).to.equal(3600)
			expect(BuildLineRules.seconds("Counter1", 5 * 60)).to.equal(60)
			expect(BuildLineRules.seconds("Counter4", 12 * 3600)).to.equal(6 * 3600)
			expect(BuildLineRules.seconds("Chandelier", 4 * 3600)).to.equal(4 * 3600) -- step 5: 12 h at most
			expect(BuildLineRules.seconds("Garden", 20 * 3600)).to.equal(20 * 3600) -- a room keeps its time
			-- every step of every line, as the game prices it: a first step a minute at most, none over 12 hours
			for _, line in BuildLineRules.LINES do
				for step, id in line.ids do
					local item = BuildRules.item(id, ON)
					if item then
						local most = BuildLineRules.STEP_SECONDS[step]
						expect(item.seconds <= most).to.equal(true)
						expect(item.seconds <= 12 * 3600).to.equal(true)
						if step == 1 then
							expect(item.seconds <= 60).to.equal(true)
						end
					end
				end
			end
		end)

		it(
			"makes a step need the one before, and a line's first step the build that opens its row",
			function()
				expect(BuildLineRules.requires("Counter2", "Counter1", all)).to.equal("Counter1")
				expect(BuildLineRules.requires("RugSet", nil, all)).to.equal("PottedPlants")
				expect(BuildLineRules.requires("Chandelier", nil, all)).to.equal("FishTank")
				expect(BuildLineRules.requires("Rinser1", nil, all)).to.equal("SecondTub")
				expect(BuildLineRules.requires("SpaSign1", nil, all)).to.equal("Counter1")
				expect(BuildLineRules.requires("SecondTub", nil, all)).to.equal(nil)
				expect(BuildLineRules.requires("Counter1", nil, all)).to.equal(nil)
				expect(BuildLineRules.requires("CatHotel", nil, all)).to.equal("ThirdTub")
				expect(BuildLineRules.requires("Garden", nil, all)).to.equal("FourthTub")
				expect(BuildLineRules.requires("HotelRoom3", "CatHotel", all)).to.equal("CatHotel")
			end
		)

		it("never locks a row behind a build that is not in the game", function()
			local function noSeats(id: string): boolean
				return string.sub(id, 1, 9) ~= "WaitSeats"
			end
			-- the decor opens after the first seats; with no seats in the game it is open
			expect(BuildLineRules.requires("PottedPlants", nil, noSeats)).to.equal(nil)
			local function noPlants(id: string): boolean
				return id ~= "PottedPlants"
			end
			-- a step whose step before is out of the game needs the one before that
			expect(BuildLineRules.requires("RugSet", nil, noPlants)).to.equal("WaitSeats1")
			local function noTubs(id: string): boolean
				return table.find(BuildRules.TUBS, id) == nil
			end
			expect(BuildLineRules.requires("CatHotel", nil, noTubs)).to.equal(nil)
		end)

		it("says when a row is locked behind another line, and counts a line's dots", function()
			local sign = (BuildLineRules.lineOf("SpaSign1")) :: BuildLineRules.Line
			expect(BuildLineRules.rowLocked(sign, {}, all)).to.equal(true)
			expect(BuildLineRules.rowLocked(sign, { Counter1 = true }, all)).to.equal(false)
			-- a save that owns a step of the line keeps its row open
			expect(BuildLineRules.rowLocked(sign, { SpaSign1 = true }, all)).to.equal(false)
			local tubs = (BuildLineRules.lineOf("SecondTub")) :: BuildLineRules.Line
			expect(BuildLineRules.rowLocked(tubs, {}, all)).to.equal(false)
			local have, of = BuildLineRules.pips(sign, { SpaSign1 = true, SpaSign2 = true }, all)
			expect(have).to.equal(2)
			expect(of).to.equal(3)
		end)
	end)

	describe("BuildRules with buildLines", function()
		it("changes times and needs only: every price is the same", function()
			for _, id in BuildRules.IDS do
				local now = BuildRules.item(id, ON) :: BuildRules.Item
				local was = BuildRules.item(id, OFF) :: BuildRules.Item
				expect(now.price).to.equal(was.price)
				expect(now.name).to.equal(was.name)
				expect(now.slot).to.equal(was.slot)
				expect(now.seconds <= was.seconds).to.equal(true)
			end
			expect((BuildRules.item("ThirdTub", ON) :: BuildRules.Item).seconds).to.equal(5 * 60)
			expect((BuildRules.item("ThirdTub", OFF) :: BuildRules.Item).seconds).to.equal(30 * 60)
			-- the same frozen item every time it is asked for
			expect(BuildRules.item("ThirdTub", ON)).to.equal(BuildRules.item("ThirdTub", ON))
		end)

		it("refuses a step before the one it needs, on the server's own rule", function()
			local state = { coins = 100000, stations = {} :: { [string]: boolean }, builds = {} }
			local ok, why = BuildRules.canStart(state, "RugSet", ON)
			expect(ok).to.equal(false)
			expect(why).to.equal("Build the Potted Plants first")
			ok, why = BuildRules.canStart(state, "Rinser1", ON)
			expect(ok).to.equal(false)
			expect(why).to.equal("Build the Second Tub first")
			ok = BuildRules.canStart(state, "SpaSign1", ON)
			expect(ok).to.equal(false)
			ok = BuildRules.canStart(state, "CatHotel", ON)
			expect(ok).to.equal(false)
			-- open at the start
			expect((BuildRules.canStart(state, "SecondTub", ON))).to.equal(true)
			expect((BuildRules.canStart(state, "Counter1", ON))).to.equal(true)
			state.stations.SecondTub = true
			expect((BuildRules.canStart(state, "Rinser1", ON))).to.equal(true)
			-- and with the switch off all of these start as before
			local old = { coins = 100000, stations = {} :: { [string]: boolean }, builds = {} }
			expect((BuildRules.canStart(old, "RugSet", OFF))).to.equal(true)
			expect((BuildRules.canStart(old, "Rinser1", OFF))).to.equal(true)
			expect((BuildRules.canStart(old, "CatHotel", OFF))).to.equal(true)
		end)

		it("parks five builds: not offered, and kept by a save that built one", function()
			local offered = BuildRules.offered(ON)
			for id in BuildLineRules.PARKED do
				expect(table.find(offered, id)).to.equal(nil)
				expect(table.find(BuildRules.offered(OFF), id)).to.be.ok()
				expect(BuildRules.shown(id, ON)).to.equal(true)
			end
			-- the Front Garden's longer heart bars still count for a save that has it
			local _, patience = BuildRules.cataloguePerks({ FrontGarden = true }, ON)
			expect(patience > 0).to.equal(true)
			local placed = CatalogueRules.placements({ FrontGarden = true }, function(id: string)
				return BuildRules.shown(id, ON)
			end)
			expect(#placed).to.equal(1)
		end)

		it(
			"takes a parked build out of the world and the menu with buildPark, and keeps its bonus",
			function()
				local function park(flag: string): boolean
					return flag == BuildLineRules.PARK_FLAG
						or (flag ~= BuildLineRules.FLAG and ON(flag))
				end
				expect(BuildLineRules.hidden("TowelRack", true)).to.equal(true)
				expect(BuildLineRules.hidden("TowelRack", false)).to.equal(false)
				expect(BuildLineRules.hidden("PottedPlants", true)).to.equal(false)
				-- not in the menu, with buildLines off too
				local offered = BuildRules.offered(park)
				for id in BuildLineRules.PARKED do
					expect(table.find(offered, id)).to.equal(nil)
				end
				-- no model for the parked ones; the kept ones stand
				local stations = { FrontGarden = true, TowelRack = true, PottedPlants = true }
				local placed = CatalogueRules.placements(
					stations,
					function(id: string)
						return BuildRules.shown(id, park)
					end,
					nil,
					function(id: string)
						return BuildLineRules.hidden(id, true)
					end
				)
				for _, entry in placed do
					expect(string.find(entry.key, "PottedPlants", 1, true) ~= nil).to.equal(true)
				end
				expect(#placed > 0).to.equal(true)
				-- the bonus still counts, and the Build window says it in one line
				local _, patience = BuildRules.cataloguePerks(stations, park)
				expect(patience > 0).to.equal(true)
				local line = BuildViewRules.oldBuilds(stations, park) :: string
				expect(string.sub(line, 1, #BuildViewRules.OLD_LEAD)).to.equal(
					BuildViewRules.OLD_LEAD
				)
				expect(string.find(line, "Heart bars last", 1, true) ~= nil).to.equal(true)
				expect(string.find(line, "tips on wet cats", 1, true) ~= nil).to.equal(true)
				-- nothing to say with none built, or the switch off
				expect(BuildViewRules.oldBuilds({ PottedPlants = true }, park)).to.equal(nil)
				expect(BuildViewRules.oldBuilds(stations, ON)).to.equal(nil)
			end
		)
	end)

	describe("BuildViewRules with buildLines", function()
		it("shows one row a line at its next step, with the line's dots", function()
			local rows = BuildViewRules.builds({}, {}, 0, ON)
			local perLine: { [string]: number } = {}
			for _, row in rows do
				local line = BuildLineRules.lineOf(row.id)
				if line then
					perLine[line.key] = (perLine[line.key] or 0) + 1
				end
				expect(BuildLineRules.parked(row.id)).to.equal(false)
			end
			for _, count in perLine do
				expect(count).to.equal(1)
			end
			expect(perLine.Tubs).to.equal(1)
			expect(perLine.Counter).to.equal(1)
			expect(perLine.Decor).to.equal(1)
			local tub = find(rows, "SecondTub") :: BuildViewRules.Row
			expect(tub.state).to.equal("buy")
			expect(tub.pips).to.equal(0)
			expect(tub.pipsOf).to.equal(3)
			expect(tub.lockIcon).to.equal(nil)
			-- fewer rows than with the switch off
			expect(#rows < #BuildViewRules.builds({}, {}, 0, OFF)).to.equal(true)
		end)

		it(
			"shows a row locked behind another line dark: a lock and that build's picture, no sentence",
			function()
				local rows = BuildViewRules.builds({}, {}, 0, ON)
				local rinser = find(rows, "Rinser1") :: BuildViewRules.Row
				expect(rinser.state).to.equal("locked")
				expect(rinser.lockIcon).to.equal(BuildViewRules.buildIcon("SecondTub"))
				expect(rinser.say).to.equal("")
				local sign = find(rows, "SpaSign1") :: BuildViewRules.Row
				expect(sign.lockIcon).to.equal(BuildViewRules.buildIcon("Counter1"))
				local hotel = find(rows, "CatHotel") :: BuildViewRules.Row
				expect(hotel.state).to.equal("locked")
				expect(hotel.lockIcon).to.equal(BuildViewRules.buildIcon("ThirdTub"))
				-- built: the row opens with its price, and its dots count
				rows = BuildViewRules.builds({}, { SecondTub = true, Rinser1 = true }, 0, ON)
				local hose = find(rows, "Rinser2") :: BuildViewRules.Row
				expect(hose.state).to.equal("buy")
				expect(hose.lockIcon).to.equal(nil)
				expect(hose.pips).to.equal(1)
				expect(hose.pipsOf).to.equal(4)
				expect(find(rows, "Rinser1")).to.equal(nil)
			end
		)

		it("keeps each decor step's own name and words on the one Decor row", function()
			local rows = BuildViewRules.builds({}, {}, 0, ON)
			local plants = find(rows, "PottedPlants") :: BuildViewRules.Row
			expect(plants.name).to.equal("Potted Plants")
			expect(plants.state).to.equal("buy")
			expect(string.find(plants.say, "Tier", 1, true)).to.equal(nil)
			rows = BuildViewRules.builds({}, { PottedPlants = true }, 0, ON)
			local rug = find(rows, "RugSet") :: BuildViewRules.Row
			expect(rug.name).to.equal("Rug Set")
			expect(rug.pips).to.equal(1)
			expect(rug.pipsOf).to.equal(5)
			expect(string.find(rug.say, "5m", 1, true)).to.be.ok() -- step 2: 5 minutes, not 10
		end)

		it("changes nothing with the switch off", function()
			local rows = BuildViewRules.builds({}, {}, 0, OFF)
			for _, row in rows do
				expect(row.pips).to.equal(nil)
				expect(row.lockIcon).to.equal(nil)
			end
			expect(find(rows, "FrontGarden")).to.be.ok()
		end)
	end)

	describe("counterSteps (issues 1864 and 1890)", function()
		local withSteps = table.clone(withLines)
		table.insert(withSteps, BuildRules.COUNTER_STEPS_FLAG)
		local STEPS = flags(withSteps)

		it("is off by default and needs buildLines", function()
			expect(BuildRules.COUNTER_STEPS_FLAG).to.equal("counterSteps")
			expect(LiveFlags.OFF_BY_DEFAULT[BuildRules.COUNTER_STEPS_FLAG]).to.equal(true)
			expect(BuildRules.counterStepsOn(STEPS)).to.equal(true)
			expect(BuildRules.counterStepsOn(ON)).to.equal(false)
			local alone = table.clone(GAME)
			table.insert(alone, BuildRules.COUNTER_STEPS_FLAG)
			expect(BuildRules.counterStepsOn(flags(alone))).to.equal(false)
		end)

		it(
			"falls back when buildCatalogue is off, since no Counter step can be bought (issue 2956)",
			function()
				local noCatalogue = table.clone(withSteps)
				table.remove(noCatalogue, table.find(noCatalogue, "buildCatalogue") :: number)
				expect(BuildRules.counterStepsOn(flags(noCatalogue))).to.equal(false)
			end
		)

		it("gives the counter 3 places and one more a Counter step, never more than 6", function()
			local stations: { [string]: boolean } = {}
			expect(BuildRules.counterPlaces(stations, STEPS)).to.equal(3)
			stations.Counter1 = true
			expect(BuildRules.counterPlaces(stations, STEPS)).to.equal(4)
			stations.Counter2 = true
			expect(BuildRules.counterPlaces(stations, STEPS)).to.equal(5)
			stations.Counter3 = true
			expect(BuildRules.counterPlaces(stations, STEPS)).to.equal(6)
			stations.Counter4 = true
			expect(BuildRules.counterPlaces(stations, STEPS)).to.equal(6)
			-- tubs and other lines add no place
			expect(BuildRules.counterPlaces({ SecondTub = true, SpaSign1 = true }, STEPS)).to.equal(
				3
			)
		end)

		it("knows what each step gives: 4, 5, 6, and nothing more for the last", function()
			expect(BuildRules.counterStepPlaces("Counter1")).to.equal(4)
			expect(BuildRules.counterStepPlaces("Counter2")).to.equal(5)
			expect(BuildRules.counterStepPlaces("Counter3")).to.equal(6)
			expect(BuildRules.counterStepPlaces("Counter4")).to.equal(nil)
			expect(BuildRules.counterStepPlaces("SecondTub")).to.equal(nil)
			expect(BuildRules.counterStepPlaces("Nope")).to.equal(nil)
		end)

		it(
			"says the cats that can wait on a Counter step's row, and takes them out again",
			function()
				local rows = BuildViewRules.builds({}, {}, 0, STEPS)
				local first = find(rows, "Counter1") :: BuildViewRules.Row
				local perk = (CatalogueRules.perk("Counter1") :: CatalogueRules.Perk).say
				expect(first.does).to.equal(`4 cats can wait · {perk}`)
				expect(string.find(first.say, "4 cats can wait", 1, true)).to.be.ok()
				local rest = BuildViewRules.restOf(first, BuildViewRules.doesOf(first))
				expect(string.find(rest, "cats can wait", 1, true)).to.equal(nil)
				expect(string.find(rest, perk, 1, true)).to.equal(nil)
				-- the last step keeps 6, so it says only its tips
				rows = BuildViewRules.builds(
					{},
					{ Counter1 = true, Counter2 = true, Counter3 = true },
					0,
					STEPS
				)
				local last = find(rows, "Counter4") :: BuildViewRules.Row
				expect(string.find(last.say, "cats can wait", 1, true)).to.equal(nil)
				-- another line's row never says it, and a tub no longer says a cat waits for it
				local tub = find(rows, "SecondTub") :: BuildViewRules.Row
				expect(string.find(tub.say, "cats can wait", 1, true)).to.equal(nil)
				expect(BuildViewRules.doesOf(tub)).to.equal(BuildViewRules.TUB_STEPS_DOES)
				expect(string.find(BuildViewRules.TUB_STEPS_DOES, "waits", 1, true)).to.equal(nil)
			end
		)

		it("leaves the row as it was with the switch off", function()
			local with =
				find(BuildViewRules.builds({}, {}, 0, ON), "Counter1") :: BuildViewRules.Row
			expect(string.find(with.say, "cats can wait", 1, true)).to.equal(nil)
			expect(with.does).to.equal((CatalogueRules.perk("Counter1") :: CatalogueRules.Perk).say)
			local tub =
				find(BuildViewRules.builds({}, {}, 0, ON), "SecondTub") :: BuildViewRules.Row
			expect(BuildViewRules.doesOf(tub)).to.equal("One more cat waits, +2 coins a cat")
		end)
	end)

	describe("BuildLineRules.seconds with buildProgress (issue 2609)", function()
		it("makes every first step 10 seconds at most and leaves later steps alone", function()
			expect(BuildLineRules.seconds("SecondTub", 15, true)).to.equal(
				BuildLineRules.QUICK_FIRST
			)
			expect(BuildLineRules.seconds("Counter1", 5 * 60, true)).to.equal(10)
			expect(BuildLineRules.seconds("BrushTable", 8, true)).to.equal(8) -- already quicker
			expect(BuildLineRules.seconds("ThirdTub", 30 * 60, true)).to.equal(5 * 60)
			expect(BuildLineRules.seconds("Garden", 20 * 3600, true)).to.equal(20 * 3600)
			expect(BuildLineRules.seconds("SecondTub", 15, false)).to.equal(15)
			local quick = table.clone(withLines)
			table.insert(quick, BuildLineRules.QUICK_FLAG)
			local QUICK = flags(quick)
			for _, line in BuildLineRules.LINES do
				local item = BuildRules.item(line.ids[1], QUICK)
				if item then
					expect(item.seconds <= BuildLineRules.QUICK_FIRST).to.equal(true)
				end
			end
			-- the switch off keeps the old times, from the same cache
			local tub = BuildRules.item("SecondTub", ON) :: BuildRules.Item
			expect(tub.seconds).to.equal(15)
			expect((BuildRules.item("SecondTub", QUICK) :: BuildRules.Item).seconds).to.equal(10)
		end)
	end)
end
