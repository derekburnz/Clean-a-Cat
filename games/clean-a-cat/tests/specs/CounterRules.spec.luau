--!strict
return function()
	local CounterRules = require(game:GetService("ReplicatedStorage").Shared.CounterRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("CounterRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.FLAG]).to.equal(true)
		end)

		it(
			"knows which counter place a plot piece belongs to (counterGrow, issues 2000 and 1982)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.GROW_FLAG]).to.equal(true)
				local plot = "CleanACat_Area_SpaPlotInside"
				expect(CounterRules.pieceOf(`{plot}_CounterPlace4`)).to.equal(4)
				expect(CounterRules.pieceOf(`{plot}_CounterPlace4_Barrier`)).to.equal(4)
				expect(CounterRules.pieceOf(`{plot}_CounterMat6`)).to.equal(6)
				-- the pickup end always stands, and other pieces are no place's
				expect(CounterRules.pieceOf(`{plot}_Counter`)).to.equal(nil)
				expect(CounterRules.pieceOf(`{plot}_Counter_Barrier`)).to.equal(nil)
				expect(CounterRules.pieceOf(`{plot}_CounterPlace2_Top`)).to.equal(nil)
				expect(CounterRules.pieceOf(`{plot}_CounterPlace0`)).to.equal(nil)
				expect(CounterRules.pieceOf("SpotCounterCat3")).to.equal(nil)
				expect(CounterRules.pieceOf("")).to.equal(nil)
			end
		)

		it(
			"knows the plot's own counter pieces and spots, which the wall counter replaces",
			function()
				local plot = "CleanACat_Area_SpaPlotInside"
				for _, piece in
					{
						"_Counter",
						"_Counter_Decor",
						"_Counter_Barrier",
						"_CounterPlace1",
						"_CounterPlace6_Barrier",
						"_CounterMat3",
						"_PickupMat",
					}
				do
					expect(CounterRules.plotOwn(plot .. piece)).to.equal(true)
				end
				for _, piece in
					{ "", "_Wall", "_Decor", "_Tiles", "_Show_Tier2_Floor_Decor", "_Trim" }
				do
					expect(CounterRules.plotOwn(plot .. piece)).to.equal(false)
				end
				for _, spot in
					{
						"SpotCounter1",
						"SpotCounterCat6",
						"SpotCounterCrate2",
						"SpotCounterTier",
						"SpotPickup",
						"SpotPickupCat",
						"SpotPickupSign",
						"SpotDropOffSign",
					}
				do
					expect(CounterRules.plotOwnSpot(spot)).to.equal(true)
				end
				for _, spot in
					{ "SpotTub", "SpotWallpaper", "SpotQueue1", "SpotWaitSeats", "Tools" }
				do
					expect(CounterRules.plotOwnSpot(spot)).to.equal(false)
				end
				-- the wall counter's pieces are named as the plot's were, so counterGrow works on it unchanged
				local wall = "CleanACat_Area_SpaCounterWall"
				expect(CounterRules.pieceOf(`{wall}_CounterPlace5`)).to.equal(5)
				expect(CounterRules.pieceOf(`{wall}_CounterMat2`)).to.equal(2)
				expect(CounterRules.pieceOf(wall)).to.equal(nil)
				expect(CounterRules.pieceOf("CleanACat_Theme_GingerbreadCounterWall_CounterPlace4")).to.equal(
					4
				)
			end
		)

		it("shows a counter piece only for a place the spa has", function()
			expect(CounterRules.pieceShown(3, 3)).to.equal(true)
			expect(CounterRules.pieceShown(4, 3)).to.equal(false)
			expect(CounterRules.pieceShown(6, 6)).to.equal(true)
			expect(CounterRules.pieceShown(6, nil)).to.equal(true) -- no count: the whole counter
			expect(CounterRules.pieceShown(6, 0 / 0)).to.equal(true)
		end)

		it("keeps every mat shown while matStay is on, off at first (issue 4192)", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.MAT_STAY_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.MAT_STAY_FLAG]).to.equal(true)
			expect(CounterRules.matsHide(true, false)).to.equal(true) -- as before
			expect(CounterRules.matsHide(true, true)).to.equal(false) -- matStay wins
			expect(CounterRules.matsHide(false, true)).to.equal(false)
			expect(CounterRules.matsHide(false, false)).to.equal(false)
		end)

		it(
			"hides an empty place's mat only behind emptyMatHide, off at first (issue 3131)",
			function()
				expect(table.find(LiveFlags.KEYS, CounterRules.EMPTY_MAT_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.EMPTY_MAT_FLAG]).to.equal(true)
				-- only a place's mat, on every plot and on the wall counter
				expect(CounterRules.matPlace("CleanACat_Area_SpaPlotInside_CounterMat3")).to.equal(
					3
				)
				expect(CounterRules.matPlace("CleanACat_Area_SpaCounterWall_CounterMat6")).to.equal(
					6
				)
				expect(CounterRules.matPlace("CleanACat_Area_SpaPlotBig_CounterMat1")).to.equal(1)
				expect(CounterRules.matPlace("CleanACat_Area_SpaPlotInside_CounterPlace3")).to.equal(
					nil
				)
				expect(CounterRules.matPlace("CleanACat_Area_SpaPlotInside_CounterPlace3_Barrier")).to.equal(
					nil
				)
				expect(CounterRules.matPlace("CleanACat_Area_SpaPlotInside_PickupMat")).to.equal(
					nil
				)
				expect(CounterRules.matPlace("CleanACat_Area_SpaPlotInside_CounterMat0")).to.equal(
					nil
				)
				-- a cat sits from its set-down on; none before, none without a place
				expect(CounterRules.seatedPlace(2, nil, 10)).to.equal(2)
				expect(CounterRules.seatedPlace(2, 9, 10)).to.equal(2)
				expect(CounterRules.seatedPlace(2, 10, 10)).to.equal(2)
				expect(CounterRules.seatedPlace(2, 11, 10)).to.equal(nil)
				expect(CounterRules.seatedPlace(nil, nil, 10)).to.equal(nil)
				expect(CounterRules.seatedPlace(1.5, nil, 10)).to.equal(nil)
				expect(CounterRules.seatedPlace(0, nil, 10)).to.equal(nil)
			end
		)

		it("ships the crate behind its own switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.CRATE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.CRATE_FLAG]).to.equal(true)
		end)

		it("times the crate from when the customer reaches the counter", function()
			local setAt, readyAt = CounterRules.settleTimes(110, 100)
			expect(setAt).to.equal(110)
			expect(readyAt).to.equal(110 + CounterRules.SETTLE_SECONDS)
			-- already there: the cat sits at once, with no crate
			local nowSet, nowReady = CounterRules.settleTimes(nil, 100)
			expect(nowSet).to.equal(100)
			expect(nowReady).to.equal(100)
			local pastSet, pastReady = CounterRules.settleTimes(90, 100)
			expect(pastSet).to.equal(100)
			expect(pastReady).to.equal(100)
		end)

		it("ships the carrier's one cat behind carrierOneCat, off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.ONE_CAT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.ONE_CAT_FLAG]).to.equal(true)
		end)

		it("keeps the cat in the carrier until every device has played the set-down", function()
			local ready = 110 + CounterRules.SETTLE_SECONDS
			-- walking in: the whole walk, the set-down and the grace
			local whole = 10 + CounterRules.SETTLE_SECONDS + CounterRules.SPARE_GRACE
			expect(math.abs(CounterRules.spareWait(110, ready, 100) - whole) < 1e-6).to.equal(true)
			-- the cat sits: only the grace is left, then nothing
			expect(CounterRules.spareWait(110, ready, ready)).to.equal(CounterRules.SPARE_GRACE)
			expect(CounterRules.spareWait(110, ready, ready + CounterRules.SPARE_GRACE)).to.equal(0)
			expect(CounterRules.spareWait(110, ready, ready + 60)).to.equal(0)
			expect(CounterRules.SPARE_GRACE >= 1).to.equal(true)
		end)

		it("lets the cat in the carrier go at once when no set-down plays", function()
			-- drawn at their place: both times are now
			expect(CounterRules.spareWait(100, 100, 100)).to.equal(0)
			expect(CounterRules.spareWait(100, 100, 100, false)).to.equal(0)
			-- a newcomer with both the same still gets a whole set-down on each device
			local setDown = CounterRules.SETTLE_SECONDS + CounterRules.SPARE_GRACE
			expect(math.abs(CounterRules.spareWait(100, 100, 100, true) - setDown) < 1e-6).to.equal(
				true
			)
		end)

		it("tells the carrier's own cat from the packed one", function()
			expect(CounterRules.isCarrierCat("CleanACat_Cat_Smudge_Dirty")).to.equal(true)
			expect(CounterRules.isCarrierCat(CounterRules.PACKED_NAME)).to.equal(false)
			expect(CounterRules.isCarrierCat(CounterRules.CAT_NAME)).to.equal(false)
			expect(CounterRules.isCarrierCat("CleanACat_Prop_Carrier_Door_Swing")).to.equal(false)
		end)

		it("ships helpers waiting for a settled cat behind helperSettle, off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.HELPER_SETTLE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.HELPER_SETTLE_FLAG]).to.equal(true)
		end)

		it("ships the counter cat's own dirt level behind counterDirt, off", function()
			expect(table.find(LiveFlags.KEYS, CounterRules.DIRT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[CounterRules.DIRT_FLAG]).to.equal(true)
		end)

		it("lets a cat be taken only once it sits", function()
			expect(CounterRules.settled(112.4, 112)).to.equal(false)
			expect(CounterRules.settled(112.4, 112.4)).to.equal(true)
			expect(CounterRules.settled(nil, 0)).to.equal(true)
			expect(CounterRules.settled("soon", 0)).to.equal(true)
		end)

		it("maps a shown place to the server's line, with or without a cat at the door", function()
			-- the door cat is shown first: place 1 is it, place 2 the line's first
			expect(CounterRules.entryFor(1, true, 3)).to.equal(0)
			expect(CounterRules.entryFor(2, true, 3)).to.equal(1)
			expect(CounterRules.entryFor(4, true, 3)).to.equal(3)
			expect(CounterRules.entryFor(5, true, 3)).to.equal(nil)
			expect(CounterRules.entryFor(1, false, 3)).to.equal(1)
			expect(CounterRules.entryFor(3, false, 3)).to.equal(3)
			expect(CounterRules.entryFor(4, false, 3)).to.equal(nil)
			expect(CounterRules.entryFor(0, false, 3)).to.equal(nil)
		end)

		it("takes a cat from the back and puts the door cat back in front", function()
			local line = { "Tux", "Ginger", "Calico" }
			local orders = { { id = "t" }, { id = "g" }, { id = "c" } }
			local kind, order =
				CounterRules.swapIn(line, orders, 3, { kind = "Siamese", order = { id = "s" } })
			expect(kind).to.equal("Calico")
			expect((order :: any).id).to.equal("c")
			expect(line[1]).to.equal("Siamese")
			expect(line[2]).to.equal("Tux")
			expect(line[3]).to.equal("Ginger")
			expect(#line).to.equal(3)
			expect(orders[1].id).to.equal("s")
			expect(orders[3].id).to.equal("g")
			expect(#orders).to.equal(3)
		end)

		it("takes without a door cat and leaves the rest in order", function()
			local line = { "Tux", "Ginger" }
			local orders = { 1, 2 }
			local kind, order = CounterRules.swapIn(line, orders, 2, nil)
			expect(kind).to.equal("Ginger")
			expect(order).to.equal(2)
			expect(#line).to.equal(1)
			expect(line[1]).to.equal("Tux")
			expect(#orders).to.equal(1)
		end)

		it("refuses a place not in the line, or a line out of step with its orders", function()
			local line = { "Tux" }
			local orders = { 1 }
			expect(CounterRules.swapIn(line, orders, 2, nil)).to.equal(nil)
			expect(CounterRules.swapIn(line, orders, 0, nil)).to.equal(nil)
			expect(CounterRules.swapIn(line, { 1, 2 }, 1, nil)).to.equal(nil)
			expect(#line).to.equal(1)
		end)
	end)

	describe("catsIn (photoMove, issue 5192)", function()
		-- a stand-in for an Instance that counts the attribute reads (the cloud tests make no real ones)
		local reads = 0
		local function piece(class: string, name: string, place: number?, children: { any }?): any
			local kids: { any } = children or {}
			local item = {}
			function item:IsA(what: string): boolean
				return what == class
			end
			function item:GetAttribute(key: string): any
				reads += 1
				return if key == CounterRules.PLACE_ATTRIBUTE then place else nil
			end
			function item:GetChildren(): { any }
				return kids
			end
			function item:FindFirstChild(want: string): any
				for _, kid in kids do
					if kid.Name == want then
						return kid
					end
				end
				return nil
			end
			function item:GetDescendants(): { any }
				local all: { any } = {}
				for _, kid in kids do
					table.insert(all, kid)
					table.move(kid:GetDescendants(), 1, #kid:GetDescendants(), #all + 1, all)
				end
				return all
			end
			(item :: any).Name = name
			return item
		end
		local function parts(count: number): { any }
			local list: { any } = {}
			for _ = 1, count do
				table.insert(list, piece("Part", "Body"))
			end
			return list
		end
		-- a full line of 8: six cats on the counter, one with no place (packed), one customer with no cat
		local function line(): any
			local figures: { any } = {}
			for index = 1, 8 do
				local kids = parts(40)
				if index < 8 then
					local place = if index < 7 then index else nil
					table.insert(kids, piece("Model", CounterRules.CAT_NAME, place, parts(30)))
				end
				table.insert(figures, piece("Model", `Customer{index}`, nil, kids))
			end
			return piece("Folder", "Customers", nil, figures)
		end

		it("finds the same cats with one look per customer", function()
			local folder = line()
			local old, quick = CounterRules.catsIn(folder, false), CounterRules.catsIn(folder, true)
			local count = 0
			for cat, place in old do
				count += 1
				expect(quick[cat]).to.equal(place)
			end
			for cat in quick do
				expect(old[cat] ~= nil).to.equal(true)
			end
			expect(count).to.equal(6)
		end)

		it("never reads a customer's parts", function()
			local folder = line()
			reads = 0
			CounterRules.catsIn(folder, false)
			expect(reads > 500).to.equal(true)
			reads = 0
			CounterRules.catsIn(folder, true)
			expect(reads <= 8).to.equal(true)
		end)
	end)

	describe("putting a cat back (switch catBack, issue 1930)", function()
		it("puts the line back as it was before a take from behind the front", function()
			-- at the door Siamese; on the counter Tux, Ginger, Marble. The player takes Ginger (entry 2).
			local line = { "Tux", "Ginger", "Marble" }
			local orders = { { id = "t" }, { id = "g" }, { id = "m" } }
			local front = { id = "s" }
			local kind, order =
				CounterRules.swapIn(line, orders, 2, { kind = "Siamese", order = front })
			expect(table.concat(line, ",")).to.equal("Siamese,Tux,Marble")
			-- and puts it back
			local doorKind, doorOrder = CounterRules.backIn(
				line,
				orders,
				{ kind = kind :: string, order = order :: any },
				2,
				front
			)
			expect(doorKind).to.equal("Siamese")
			expect(doorOrder).to.equal(front)
			expect(table.concat(line, ",")).to.equal("Tux,Ginger,Marble")
			expect(orders[1].id).to.equal("t")
			expect(orders[2].id).to.equal("g")
			expect(orders[3].id).to.equal("m")
			expect(#orders).to.equal(3)
		end)

		it("puts the last cat of the line back at the end", function()
			local line = { "Siamese", "Tux" }
			local front = { id = "s" }
			local orders = { front, { id = "t" } }
			local kind = CounterRules.backIn(
				line,
				orders,
				{ kind = "Marble", order = { id = "m" } },
				2,
				front
			)
			expect(kind).to.equal("Siamese")
			expect(table.concat(line, ",")).to.equal("Tux,Marble")
			expect(orders[2].id).to.equal("m")
		end)

		it("changes nothing when the front is no longer the cat that stood at the door", function()
			local line = { "Tux", "Marble" }
			local orders = { { id = "t" }, { id = "m" } }
			local held = { kind = "Ginger", order = { id = "g" } }
			-- a helper took it meanwhile, or its customer left
			expect(CounterRules.backIn(line, orders, held, 2, { id = "s" })).to.equal(nil)
			-- the take was of the front cat itself: nothing was swapped
			expect(CounterRules.backIn(line, orders, held, nil, nil)).to.equal(nil)
			-- a line out of step with its orders
			expect(CounterRules.backIn(line, { orders[1] }, held, 1, orders[1])).to.equal(nil)
			expect(table.concat(line, ",")).to.equal("Tux,Marble")
			expect(#orders).to.equal(2)
		end)

		it("gives no new customer and changes no order in 20 takes and put backs", function()
			local line = { "Tux", "Ginger", "Marble" }
			local orders =
				{ { id = "t", since = 5 }, { id = "g", since = 6 }, { id = "m", since = 7 } }
			local front = { id = "s", since = 9 }
			local doorKind: string? = "Siamese"
			for turn = 1, 20 do
				local entry = turn % 3 + 1
				local kind, order = CounterRules.swapIn(
					line,
					orders,
					entry,
					{ kind = doorKind :: string, order = front }
				)
				-- carried: the line holds as many as before, so with its place kept nobody may join
				expect(#line).to.equal(3)
				expect(CounterRules.waiting(4, "arms", true)).to.equal(3)
				doorKind = CounterRules.backIn(
					line,
					orders,
					{ kind = kind :: string, order = order :: any },
					entry,
					front
				)
				expect(doorKind).to.equal("Siamese")
			end
			expect(table.concat(line, ",")).to.equal("Tux,Ginger,Marble")
			expect(orders[1].id .. orders[2].id .. orders[3].id).to.equal("tgm")
			-- each heart bar started when it did: a put back gains no time
			expect(orders[1].since + orders[2].since + orders[3].since).to.equal(18)
		end)

		it("keeps the place of a cat in the arms only with the switch", function()
			expect(CounterRules.waiting(4, nil, true)).to.equal(4)
			expect(CounterRules.waiting(4, "door", false)).to.equal(3)
			expect(CounterRules.waiting(4, "door", true)).to.equal(3)
			expect(CounterRules.waiting(4, "arms", false)).to.equal(4)
			expect(CounterRules.waiting(4, "arms", nil)).to.equal(4)
			expect(CounterRules.waiting(4, "arms", true)).to.equal(3)
			expect(CounterRules.waiting(0, "arms", true)).to.equal(0)
		end)
	end)
end
