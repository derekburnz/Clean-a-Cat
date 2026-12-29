--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BuildViewRules = require(Shared:WaitForChild("BuildViewRules"))

	local function flags(on: { string }): (string) -> boolean
		return function(name: string): boolean
			return table.find(on, name) ~= nil
		end
	end
	local TUBS = flags({ "builds", "toolsBoard", "bowTiers", "tubBuilds", "dirtLevels" })

	local function find(rows: { BuildViewRules.Row }, id: string): BuildViewRules.Row
		for _, row in rows do
			if row.id == id then
				return row
			end
		end
		error("no row " .. id)
	end

	describe("BuildViewRules.busyOffer", function()
		local function row(state: string, say: string): BuildViewRules.Row
			return { kind = "build", id = "X", name = "X", say = say, state = state, icon = "Build" }
		end
		local ON = flags({ "busyOffer" })
		local waiting =
			{ row("running", "Ready in 5m"), row("locked", "Wait for the Second Tub to finish") }

		it("shows while the one builder is busy and a build waits on it", function()
			expect(BuildViewRules.busyOffer(waiting, 1, ON)).to.equal(true)
		end)
		it("stays away with the switch off, with two builders or with nothing waiting", function()
			expect(BuildViewRules.busyOffer(waiting, 1, flags({}))).to.equal(false)
			expect(BuildViewRules.busyOffer(waiting, 2, ON)).to.equal(false)
			expect(BuildViewRules.busyOffer({ row("locked", "Build the Second Tub first") }, 1, ON)).to.equal(
				false
			)
			expect(BuildViewRules.busyOffer({ row("buy", "100 coins") }, 1, ON)).to.equal(false)
		end)
	end)

	describe("BuildViewRules.time", function()
		it("gives the two largest parts", function()
			expect(BuildViewRules.time(45)).to.equal("45s")
			expect(BuildViewRules.time(300)).to.equal("5m")
			expect(BuildViewRules.time(5400)).to.equal("1h 30m")
			expect(BuildViewRules.time(8 * 3600)).to.equal("8h")
			expect(BuildViewRules.time(26 * 3600)).to.equal("1d 2h")
		end)
	end)

	describe("BuildViewRules.builds", function()
		it("is empty without the builds switch", function()
			expect(#BuildViewRules.builds({}, {}, 0, flags({}))).to.equal(0)
		end)

		it(
			"offers a build with its price and time, and locks one that needs another first",
			function()
				local rows = BuildViewRules.builds({}, {}, 0, TUBS)
				local second = find(rows, "SecondTub")
				expect(second.state).to.equal("buy")
				expect(second.action).to.equal("Build")
				expect(second.say).to.equal("60 coins · 15s")
				local third = find(rows, "ThirdTub")
				expect(third.state).to.equal("locked")
				expect(third.say).to.equal("Build the Second Tub first")
			end
		)

		it("counts down a running build and holds the rest with one builder", function()
			local rows = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 1000 + 600 } },
				{ SecondTub = true },
				1000,
				TUBS
			)
			expect(find(rows, "SecondTub").state).to.equal("done")
			local third = find(rows, "ThirdTub")
			expect(third.state).to.equal("running")
			expect(third.say).to.equal("Ready in 10m")
			local garden = find(rows, "Garden")
			expect(garden.state).to.equal("locked")
			expect(garden.say).to.equal("Wait for the Third Tub to finish")
		end)

		it(
			"keeps a busy row's look and marks it for the builder offer (busyRows, issue 1934)",
			function()
				local on = flags({
					"builds",
					"toolsBoard",
					"bowTiers",
					"tubBuilds",
					"dirtLevels",
					"busyRows",
					"busyOffer",
				})
				local running = { station = { item = "ThirdTub", endsAt = 1000 + 600 } }
				local rows = BuildViewRules.builds(running, { SecondTub = true }, 1000, on)
				local garden = find(rows, "Garden")
				expect(garden.state).to.equal("buy")
				expect(garden.action).to.equal("Build")
				expect(garden.busy).to.equal(true)
				expect(string.find(garden.say, "Wait for", 1, true)).to.equal(nil)
				expect(BuildViewRules.busyOffer(rows, 1, on)).to.equal(true)
				-- the running build itself is never marked
				expect(find(rows, "ThirdTub").busy).to.equal(nil)
				-- with both builders the row is not marked: it builds, or waits in words
				local both = BuildViewRules.builds(running, { SecondTub = true }, 1000, on, 2)
				expect(find(both, "Garden").busy).to.equal(nil)
			end
		)

		it(
			"lets a second build of the same kind start with the pass (anyTwoBuilds, issue 4049)",
			function()
				local on = flags({
					"builds",
					"tubBuilds",
					"dirtLevels",
					"buildCatalogue",
					"anyTwoBuilds",
				})
				local off = flags({ "builds", "tubBuilds", "dirtLevels", "buildCatalogue" })
				local running = { station = { item = "ThirdTub", endsAt = 2000 } }
				local built = { SecondTub = true }
				local function waits(rows: { any }): number
					local n = 0
					for _, row in rows do
						if row.kind == "build" and string.find(row.say, "Wait for", 1, true) then
							n += 1
						end
					end
					return n
				end
				-- one build runs: with the pass and the switch no row waits for it
				expect(waits(BuildViewRules.builds(running, built, 1000, on, 2))).to.equal(0)
				-- without the switch the rows of the same kind wait, as before
				expect(waits(BuildViewRules.builds(running, built, 1000, off, 2)) > 0).to.equal(
					true
				)
				-- two builds run, one in the Second Builder's slot: both show their time, every other row waits
				local two = {
					station = { item = "ThirdTub", endsAt = 2000 },
					extra = { item = "Garden", endsAt = 3000 },
				}
				local rows = BuildViewRules.builds(two, built, 1000, on, 2)
				expect(find(rows, "ThirdTub").state).to.equal("running")
				expect(find(rows, "Garden").state).to.equal("running")
				expect(waits(rows) > 0).to.equal(true)
			end
		)

		it("lets the other slot start with the Second Builder", function()
			local rows = BuildViewRules.builds(
				{ station = { item = "ThirdTub", endsAt = 2000 } },
				{ SecondTub = true },
				1000,
				TUBS,
				2
			)
			expect(find(rows, "Garden").state).to.equal("buy")
		end)
	end)

	describe("BuildViewRules.upgrades", function()
		it("sells tools not owned and the next bow", function()
			local rows = BuildViewRules.upgrades(TUBS, function(): boolean
				return false
			end, "Silk")
			expect(find(rows, "BubbleSoap").action).to.equal("Buy")
			local bow = find(rows, "Satin")
			expect(bow.kind).to.equal("bow")
			expect(bow.name).to.equal("Satin bow")
		end)

		it("marks an owned tool as yours", function()
			local rows = BuildViewRules.upgrades(TUBS, function(id: string): boolean
				return id == "BubbleSoap"
			end, nil)
			expect(find(rows, "BubbleSoap").state).to.equal("done")
		end)

		it("shows the best bow as owned at the top tier", function()
			local rows = BuildViewRules.upgrades(TUBS, function(): boolean
				return false
			end, "Golden")
			expect(find(rows, "Golden").state).to.equal("done")
		end)

		it("keeps each hand tool one fixed row that steps up and reads Maxed (toolRows)", function()
			local ON = flags({ "toolsBoard", "toolLevels", "toolRows", "washPace" })
			local none = function(): boolean
				return false
			end
			local rows = BuildViewRules.upgrades(ON, none, nil)
			local sponge = find(rows, "BubbleSoap")
			expect(sponge.price).to.equal(30)
			local brush = find(rows, "ProBrush")
			expect(brush.price).to.equal(300)
			local keyBefore = BuildViewRules.keyOf(brush, false)
			-- Pro Brush bought: the row is the Super Brush now, same place, its price and picture the next level
			local after = BuildViewRules.upgrades(ON, function(id: string): boolean
				return id == "ProBrush"
			end, nil)
			local next = find(after, "BrushL3")
			expect(next.price).to.equal(1500)
			expect(BuildViewRules.keyOf(next, false)).to.equal(keyBefore)
			-- the top level owned: Maxed, no price, not hidden
			local top = BuildViewRules.upgrades(ON, function(id: string): boolean
				return id == "ProBrush" or id == "BrushL3"
			end, nil)
			local maxed = find(top, "BrushL3")
			expect(maxed.maxed).to.equal(true)
			expect(maxed.action).to.equal("Maxed")
			expect(maxed.price).to.equal(nil)
			-- the order keeps the board's order whatever the prices
			local order = BuildViewRules.order(top, ON)
			expect(order[1]).to.equal("tool:Sponge")
			expect(order[2]).to.equal("tool:Brush")
		end)

		it(
			"keeps every maxed tool and the bow as a Maxed row, the bow last (toolsMaxed)",
			function()
				local all = function(_id: string): boolean
					return true
				end
				for _, tiers in { true, false } do
					local list = {
						"toolsBoard",
						"toolLevels",
						"toolRows",
						"washPace",
						"bowTiers",
						"buildStepOrder",
						"toolsMaxed",
					}
					if tiers then
						table.insert(list, "tierSlots")
					end
					local on = flags(list)
					local rows = BuildViewRules.upgrades(on, all, "Golden")
					expect(#rows).to.equal(5)
					for _, row in rows do
						expect(row.maxed).to.equal(true)
						expect(row.action).to.equal("Maxed")
						expect(row.price).to.equal(nil)
					end
					local order = BuildViewRules.order(rows, on)
					expect(table.concat(order, ",")).to.equal(
						"tool:Sponge,tool:Brush,tool:Shower,tool:Clipper,Golden"
					)
				end
			end
		)

		it("keeps the Brush at level 2 while level 3 is not for sale (toolsMaxed)", function()
			local owns = function(id: string): boolean
				return id == "ProBrush"
			end
			local base = { "toolsBoard", "toolLevels", "toolRows" }
			local gone = BuildViewRules.upgrades(flags(base), owns, nil)
			for _, row in gone do
				expect(row.id == "ProBrush").to.equal(false)
			end
			table.insert(base, "toolsMaxed")
			local kept = find(BuildViewRules.upgrades(flags(base), owns, nil), "ProBrush")
			expect(kept.maxed).to.equal(true)
			-- not bought yet: still a plain Buy
			local none = BuildViewRules.upgrades(flags(base), function(): boolean
				return false
			end, nil)
			expect(find(none, "ProBrush").action).to.equal("Buy")
		end)

		it("shows the steep prices on every row (toolSteep)", function()
			local on = flags({
				"toolsBoard",
				"toolLevels",
				"toolRows",
				"washPace",
				"bowTiers",
				"tierSlots",
				"toolLocks",
				"toolSteep",
			})
			local rows = BuildViewRules.upgrades(on, function(id: string): boolean
				return id == "ClipperL2"
			end, "Ribbon")
			expect(find(rows, "BubbleSoap").price).to.equal(30)
			expect(find(rows, "ClipperL3").price).to.equal(20000)
			local silk = find(rows, "Silk")
			expect(silk.price).to.equal(300)
			expect(string.find(silk.say, "300 coins", 1, true) ~= nil).to.equal(true)
			expect(string.find(find(rows, "Golden").say, "10000 coins", 1, true) ~= nil).to.equal(
				true
			)
		end)

		it(
			"says what every tool does, a level 3 not the same as its level 2 (issue 5098)",
			function()
				local ToolRules = require(Shared:WaitForChild("ToolRules"))
				local seen: { [string]: string } = {}
				local missing: { string } = {}
				for _, id in ToolRules.IDS do
					local does = BuildViewRules.doesOf({
						kind = "tool",
						id = id,
						name = id,
						say = "",
						state = "buy",
						icon = "Build",
					})
					if does == nil then
						table.insert(missing, id)
					elseif seen[does] then
						error(`{id} says the same as {seen[does]}: {does}`)
					else
						seen[does] = id
					end
				end
				expect(table.concat(missing, " ")).to.equal("")
			end
		)

		it("is empty without the Tools board switch", function()
			expect(#BuildViewRules.upgrades(flags({ "bowTiers" }), function(): boolean
				return false
			end, nil)).to.equal(0)
		end)
	end)

	describe("BuildViewRules.sameShape", function()
		local function row(id: string, say: string, state: string?): BuildViewRules.Row
			return {
				kind = "build",
				id = id,
				name = id,
				say = say,
				state = state or "building",
				action = nil,
				icon = "Build",
			}
		end

		it("is true when only the words change, as a countdown ticks", function()
			expect(BuildViewRules.sameShape({ row("tub2", "5m") }, { row("tub2", "4m") })).to.equal(
				true
			)
		end)

		it("is false when a row's state, order or count changes", function()
			expect(
				BuildViewRules.sameShape({ row("tub2", "5s") }, { row("tub2", "Built", "done") })
			).to.equal(false)
			expect(
				BuildViewRules.sameShape(
					{ row("a", "1m"), row("b", "2m") },
					{ row("b", "2m"), row("a", "1m") }
				)
			).to.equal(false)
			expect(BuildViewRules.sameShape({ row("a", "1m") }, {})).to.equal(false)
		end)
	end)

	describe("BuildViewRules.order and arrange (switch buildOrder, issue 1648)", function()
		local function row(id: string, state: string, price: number?): BuildViewRules.Row
			return {
				kind = "tool", -- no BuildRules lookup: the price is the row's own
				id = id,
				name = id,
				say = "",
				state = state,
				icon = "",
				price = price,
			}
		end
		local none = flags({})

		it("puts what can be built now first, cheapest first, then locked, then built", function()
			local rows = {
				row("Built", "done"),
				row("Dear", "buy", 25000),
				row("LockedCheap", "locked", 10),
				row("Cheap", "buy", 1500),
				row("Running", "running"),
				row("Owned", "done"),
			}
			local order = BuildViewRules.order(rows, none)
			expect(table.concat(order, ",")).to.equal("Running,Cheap,Dear,LockedCheap,Built,Owned")
		end)

		it("keeps the board's order on a tie", function()
			local rows = { row("B", "buy", 100), row("A", "buy", 100), row("C", "buy", 50) }
			expect(table.concat(BuildViewRules.order(rows, none), ",")).to.equal("C,B,A")
		end)

		it("lists the Cat Hotel above the Garden for a new save", function()
			local on = flags({
				"builds",
				"tubBuilds",
				"dirtLevels",
				"catHotel",
				"expansionDoor",
				"buildWindow",
			})
			local rows = BuildViewRules.builds({}, {}, 0, on)
			local arranged = BuildViewRules.arrange(rows, BuildViewRules.order(rows, on), on)
			local place: { [string]: number } = {}
			for index, item in arranged do
				place[item.id] = index
			end
			expect(place.CatHotel ~= nil and place.Garden ~= nil).to.equal(true)
			expect(place.CatHotel < place.Garden).to.equal(true)
			expect(#arranged).to.equal(#rows)
		end)

		it(
			"keeps every row in its place while the window is open, whatever its state becomes",
			function()
				local before =
					{ row("A", "buy", 300), row("B", "buy", 100), row("C", "locked", 50) }
				local order = BuildViewRules.order(before, none) -- B, A, C
				local after = {
					row("A", "done"),
					row("B", "running"),
					row("C", "buy", 50),
					row("New", "buy", 1),
				}
				local arranged = BuildViewRules.arrange(after, order, none)
				local ids: { string } = {}
				for index, item in arranged do
					ids[index] = item.id
				end
				expect(table.concat(ids, ",")).to.equal("B,A,C,New")
				expect(arranged[1]).to.equal(after[2]) -- the same row tables, only their places change
			end
		)

		it("keeps a tier slot's place as it steps to its next build", function()
			local on = flags({ "builds", "tubBuilds", "dirtLevels", "tierSlots" })
			local first = BuildViewRules.builds({}, {}, 0, on)
			local order = BuildViewRules.order(first, on)
			local stepped = BuildViewRules.builds({}, { SecondTub = true }, 0, on)
			local arranged = BuildViewRules.arrange(stepped, order, on)
			local function placeOfTubs(list: { BuildViewRules.Row }): number
				for index, item in list do
					if BuildViewRules.keyOf(item, true) == "Tub upgrade" then
						return index
					end
				end
				return 0
			end
			local was = table.find(order, "Tub upgrade")
			expect(was ~= nil).to.equal(true)
			expect(placeOfTubs(arranged)).to.equal(was)
		end)
	end)

	describe("BuildViewRules.markShort", function()
		local function buy(id: string, price: number): BuildViewRules.Row
			return {
				kind = "tool",
				id = id,
				name = id,
				say = `{price} coins`,
				state = "buy",
				action = "Buy",
				icon = "Tools",
				price = price,
			}
		end

		it("greys a buy row the coins do not cover, and only that one", function()
			local rows = BuildViewRules.markShort({ buy("cheap", 50), buy("dear", 500) }, 120)
			expect(rows[1].short).to.equal(nil)
			expect(rows[2].short).to.equal(true)
		end)

		it("clears it once the coins reach the price, which changes the shape", function()
			local before = BuildViewRules.markShort({ buy("dear", 500) }, 120)
			local after = BuildViewRules.markShort({ buy("dear", 500) }, 500)
			expect(after[1].short).to.equal(nil)
			expect(BuildViewRules.sameShape(before, after)).to.equal(false)
		end)
		describe("tierSlots (issue 1223)", function()
			local TIERS = flags({
				"builds",
				"toolsBoard",
				"bowTiers",
				"tubBuilds",
				"dirtLevels",
				"tierSlots",
			})
			local function count(rows: { BuildViewRules.Row }, name: string): number
				local n = 0
				for _, row in rows do
					if row.name == name then
						n += 1
					end
				end
				return n
			end

			it("shows the tubs as one slot that steps up a tier after each build", function()
				local rows = BuildViewRules.builds({}, {}, 0, TIERS)
				expect(count(rows, "Tub upgrade")).to.equal(1)
				local tub = find(rows, "SecondTub")
				expect(tub.say:find("1 to 2 tubs", 1, true) ~= nil).to.equal(true)
				expect(tub.state).to.equal("buy")
				rows = BuildViewRules.builds({}, { SecondTub = true }, 0, TIERS)
				tub = find(rows, "ThirdTub")
				expect(tub.name).to.equal("Tub upgrade")
				expect(tub.say:find("2 to 3 tubs", 1, true) ~= nil).to.equal(true)
				expect(tub.icon).to.equal(BuildViewRules.buildIcon("ThirdTub"))
				rows = BuildViewRules.builds(
					{},
					{ SecondTub = true, ThirdTub = true, FourthTub = true },
					0,
					TIERS
				)
				tub = find(rows, "FourthTub")
				expect(tub.state).to.equal("done")
				expect(tub.say).to.equal("4 tubs, the most")
				expect(count(rows, "Tub upgrade")).to.equal(1)
			end)

			it("says the bow tier it goes from and to, then the best", function()
				local rows = BuildViewRules.upgrades(TIERS, function()
					return false
				end, "Ribbon")
				local bow = find(rows, "Silk")
				expect(bow.name).to.equal("Bow upgrade")
				expect(bow.say).to.equal("Tier 1 to 2 · 150 coins · +2 to +4 a cat")
				expect(bow.price).to.equal(150)
				rows = BuildViewRules.upgrades(TIERS, function()
					return false
				end, "Golden")
				bow = find(rows, "Golden")
				expect(bow.state).to.equal("done")
				expect(bow.say).to.equal("Tier 4, the best: +12 a cat")
			end)

			it("leaves every row as before with the switch off", function()
				local rows = BuildViewRules.builds({}, { SecondTub = true }, 0, TUBS)
				expect(find(rows, "SecondTub").say).to.equal("Built")
				expect(find(rows, "ThirdTub").name).to.equal("Third Tub")
				expect(find(rows, "FourthTub").state).to.equal("locked")
			end)
		end)
	end)

	-- (buildTrack, issue 1957) a build whose time is up has left its slot and is not built yet, so it is in neither
	-- list. Before this it fell through to "buy" and showed its price again, for a build already paid for.
	describe("a build waiting for its tap", function()
		it("says Tap to finish, with no price and no button", function()
			local row =
				find(BuildViewRules.builds({}, {}, 0, TUBS, 1, { SecondTub = true }), "SecondTub")
			expect(row.state).to.equal("ready")
			expect(row.say).to.equal(BuildViewRules.READY_SAY)
			expect(row.price).to.equal(nil)
			expect(row.action).to.equal(nil)
		end)

		it("still offers it as a buy when nothing waits", function()
			local row = find(BuildViewRules.builds({}, {}, 0, TUBS, 1, {}), "SecondTub")
			expect(row.state).to.equal("buy")
			expect(row.action).to.equal("Build")
		end)

		it("stays Built once it is built", function()
			local rows = BuildViewRules.builds(
				{},
				{ SecondTub = true },
				0,
				TUBS,
				1,
				{ SecondTub = true }
			)
			expect(find(rows, "SecondTub").state).to.equal("done")
		end)

		it("comes before a running build in the order", function()
			local rows = BuildViewRules.builds({}, {}, 0, TUBS, 1, { SecondTub = true })
			local places = BuildViewRules.order(rows, TUBS)
			expect(places[1]).to.equal(BuildViewRules.keyOf(find(rows, "SecondTub"), false))
		end)
	end)
end
