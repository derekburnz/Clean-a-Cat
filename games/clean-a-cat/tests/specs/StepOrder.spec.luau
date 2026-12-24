--!strict
-- Switch buildStepOrder (issue 2497): the Build window lists rows in the order a player takes them, tier by tier, each
-- tier's pieces in the tier up's order, then the tier up; the Upgrades rows cheapest first, owned last.
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildLineRules = require(Shared:WaitForChild("BuildLineRules"))
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))
	local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
	local SpaTierRules = require(Shared:WaitForChild("SpaTierRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local function ids(
		rows: { BuildViewRules.Row },
		order: { string },
		isOn: (string) -> boolean
	): { string }
		local out: { string } = {}
		for index, row in BuildViewRules.arrange(rows, order, isOn) do
			out[index] = row.id
		end
		return out
	end

	it("is off by default", function()
		expect(table.find(LiveFlags.KEYS, BuildViewRules.STEP_FLAG) ~= nil).to.equal(true)
		expect(LiveFlags.OFF_BY_DEFAULT[BuildViewRules.STEP_FLAG]).to.equal(true)
	end)

	describe("the builds", function()
		local GAME = {
			"builds",
			"tubBuilds",
			"dirtLevels",
			"buildCatalogue",
			"doorSign",
			"rinser",
			"waitSeats",
			"catHotel",
			"expansionDoor",
			BuildLineRules.FLAG,
			SpaTierRules.FLAG,
		}
		local stepped = table.clone(GAME)
		table.insert(stepped, BuildViewRules.STEP_FLAG)
		local ON = flags(stepped)

		it(
			"puts the next tier's pieces in their order, then the tier up, then later tiers",
			function()
				local rows = BuildViewRules.builds({}, {}, 0, ON)
				local list = ids(rows, BuildViewRules.order(rows, ON), ON)
				local place: { [string]: number } = {}
				for index, id in list do
					place[id] = index
				end
				local up = SpaTierRules.TIERS[1]
				local last = 0
				for _, need in up.needs do
					local at = place[need]
					if at then
						expect(at > last).to.equal(true)
						last = at
					end
				end
				expect(place[up.id] ~= nil).to.equal(true)
				expect(place[up.id] > last).to.equal(true)
				local nextUp = SpaTierRules.TIERS[2]
				if place[nextUp.id] then
					expect(place[nextUp.id] > place[up.id]).to.equal(true)
				end
				expect(#list).to.equal(#rows)
			end
		)

		it(
			"leads Spa Level 2 with the Cat Hotel, its rooms below (hotelEarly, issue 4000)",
			function()
				local early = table.clone(stepped)
				table.insert(early, BuildLineRules.EARLY_FLAG)
				table.insert(early, "noVipRoom") -- as in the game now: no old VIP Room row at Spa Level 1
				local EARLY = flags(early)
				local function places(
					built: { [string]: boolean },
					isOn: (string) -> boolean
				): { [string]: number }
					local rows = BuildViewRules.builds({}, built, 0, isOn)
					local place: { [string]: number } = {}
					for index, id in ids(rows, BuildViewRules.order(rows, isOn), isOn) do
						place[id] = index
					end
					return place
				end
				local two =
					{ SecondTub = true, Counter1 = true, WaitSeats1 = true, SpaTier2 = true }
				-- off: the locked rooms row stands first, as in Derek's picture
				local before = places(two, ON)
				expect(before.HotelRoom3 < before.ThirdTub).to.equal(true)
				expect(before.CatHotel > before.ThirdTub).to.equal(true)
				-- on: the hotel first, then the level's pieces and its tier up, the rooms after them
				local after = places(two, EARLY)
				expect(after.CatHotel).to.equal(1)
				expect(after.ThirdTub).to.equal(2)
				expect(after.HotelRoom3 > after.SpaTier3).to.equal(true)
				-- at Spa Level 1 the first builds still lead and the hotel waits below its tier up
				local start = places({}, EARLY)
				expect(start.SecondTub).to.equal(1)
				expect(start.CatHotel > start.SpaTier2).to.equal(true)
				expect(start.HotelRoom3 > start.CatHotel).to.equal(true)
				-- the hotel built: the next room is a Spa Level 2 row too, Room 4 like Room 3
				two.CatHotel = true
				two.HotelRoom3 = true
				local rooms = places(two, EARLY)
				local room = rooms.HotelRoom4 or rooms.HotelRoom3
				expect(room > rooms.ThirdTub).to.equal(true)
			end
		)

		it("puts built rows last", function()
			local rows = BuildViewRules.builds({}, { SecondTub = true }, 0, ON)
			local list = ids(rows, BuildViewRules.order(rows, ON), ON)
			local stateOf: { [string]: string } = {}
			for _, row in rows do
				stateOf[row.id] = row.state
			end
			local doneSeen = false
			for _, id in list do
				if stateOf[id] == "done" then
					doneSeen = true
				else
					expect(doneSeen).to.equal(false)
				end
			end
		end)
	end)

	describe("the upgrades", function()
		local ON =
			flags({ "toolsBoard", "bowTiers", "toolLocks", "proBrush", BuildViewRules.STEP_FLAG })

		it("lists the next buys cheapest first, locked bows after, owned tools last", function()
			local function owns(id: string): boolean
				return id == "BubbleSoap"
			end
			local rows = BuildViewRules.upgrades(ON, owns, "Ribbon")
			local list = ids(rows, BuildViewRules.order(rows, ON), ON)
			expect(table.concat(list, ",")).to.equal("ProBrush,Silk,Satin,Golden,BubbleSoap")
		end)
	end)

	it("keeps the old order with the switch off", function()
		local off = flags({ "toolsBoard", "bowTiers", "toolLocks", "proBrush" })
		local rows = BuildViewRules.upgrades(off, function(): boolean
			return false
		end, "Ribbon")
		-- the cheapest-first order of buildOrder: buys by price, then the locked ones
		local list = ids(rows, BuildViewRules.order(rows, off), off)
		expect(list[1]).to.equal("BubbleSoap")
	end)
end
