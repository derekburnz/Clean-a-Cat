--!strict
return function()
	local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)

	describe("SpaLayout builder (humanBuilder, issue 891)", function()
		it(
			"ships the human builder behind a switch that starts off, a little further from the board",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(table.find(LiveFlags.KEYS, SpaLayout.BUILDER_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.BUILDER_FLAG]).to.equal(true)
				expect(SpaLayout.BUILDER_ASSET).to.equal("CleanACat_NPC_Builder")
				expect(SpaLayout.BUILDER_OFFSET.Magnitude >= SpaLayout.KITTEN_OFFSET.Magnitude).to.equal(
					true
				)
			end
		)
	end)

	describe("SpaLayout spaTidy (issue 1756)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.TIDY_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.TIDY_FLAG]).to.equal(true)
		end)

		it("moves only the three helper stands, and only with the switch on", function()
			expect(SpaLayout.tidyShift("SpotWorkerJo", true)).to.equal(Vector3.new(1.5, 0, 0))
			expect(SpaLayout.tidyShift("SpotWorkerSam", true)).to.equal(Vector3.new(0.7, 0, 0))
			expect(SpaLayout.tidyShift("SpotWorkerLou", true)).to.equal(Vector3.new(1.7, 0, 0))
			expect(SpaLayout.tidyShift("SpotWorkerJo", false)).to.equal(Vector3.zero)
			expect(SpaLayout.tidyShift("SpotTub", true)).to.equal(Vector3.zero)
			expect(SpaLayout.tidyShift("SpotStation2", true)).to.equal(Vector3.zero)
		end)

		it(
			"keeps the shifted stands 5 studs apart and off the old VIP door's middle, on both plots (VIP door open)",
			function()
				for _, big in { false, true } do
					local function x(name: string): number
						local spot = SpaLayout.plotSpotFor(name, big) :: SpaLayout.Spot
						return spot.position.X + SpaLayout.tidyShift(name, true).X
					end
					local door = (SpaLayout.plotSpotFor("SpotGardenSide", big) :: SpaLayout.Spot).position.X
					local jo, lou, sam = x("SpotWorkerJo"), x("SpotWorkerLou"), x("SpotWorkerSam")
					expect(sam - lou >= 5).to.equal(true)
					expect(lou - jo >= 5).to.equal(true)
					-- further from the door than before, each on its own side
					expect(lou - door >= 8).to.equal(true)
					expect(door - jo >= 6).to.equal(true)
					-- Jo out of the corner: closer to the middle than before
					local was = (SpaLayout.plotSpotFor("SpotWorkerJo", big) :: SpaLayout.Spot).position.X
					expect(jo > was).to.equal(true)
				end
			end
		)

		it("leaves the extra tubs undrawn with the switch on, and nothing else", function()
			for _, id in { "SecondTub", "ThirdTub", "FourthTub" } do
				expect(SpaLayout.tidyHides(id, true)).to.equal(true)
				expect(SpaLayout.tidyHides(id, false)).to.equal(false)
			end
			for _, id in { "BrushTable", "Dryer", "BubbleBath", "Pawdicure", "VipRoom", "Garden" } do
				expect(SpaLayout.tidyHides(id, true)).to.equal(false)
			end
		end)
	end)

	describe("SpaLayout helper stands and tubs clear of walls and doors (issue 2330)", function()
		-- Measured from the models in assets/clean-a-cat/rbx, and again after issue 2325's rework of the room, which
		-- moved no wall or door: the walls' inner faces in the plot frame, the back doors' frames (BackDoorLocked and
		-- Open at SpotGardenDoor, 3.6 each side; VipLocked at SpotVipDoor, 4.6) and the front door's frame (x -9.4 to
		-- -0.6). The rework's wainscot keeps the trim's reach: the cap rail stands 0.27 off a wall, the new
		-- baseboard 0.25 and the crown moulding (11.3 studs up) 0.26.
		type Box = { minX: number, maxX: number, minZ: number, maxZ: number }
		local ROOMS: { [string]: Box } = {
			small = { minX = -18, maxX = 18, minZ = -16, maxZ = 10 },
			big = { minX = -24, maxX = 24, minZ = -16, maxZ = 16 },
			inside = { minX = -24, maxX = 24, minZ = -16, maxZ = 32 },
		}
		type Plot = { key: string, big: boolean, inside: boolean }
		local PLOTS: { Plot } = {
			{ key = "small", big = false, inside = false },
			{ key = "big", big = true, inside = false },
			{ key = "inside", big = true, inside = true },
		}
		local HOTEL_HALF = 3.6
		local VIP_HALF = 4.6
		local FRONT = { minX = -9.4, maxX = -0.6 }
		-- A wash stand (CleanACat_Station_WashStand*) with its helper at WorkerSpot, in the stand's frame; a tub
		-- (CleanACat_Station_Tub)
		local STAND: Box = { minX = -3.1, maxX = 2.9, minZ = -3.4, maxZ = 3.25 }
		local TUB: Box = { minX = -3.05, maxX = 3.05, minZ = -2.35, maxZ = 2.35 }
		local WALL_GAP = 0.75 -- the walls' trim (cap rail, baseboard) stands 0.27 out; half a stud more
		local TUB_WALL_GAP = 0.25
		local DOOR_SIDE = 0.5 -- beside a door's frame
		-- the clear path in front of a door, from the wall into the room: more than two avatars deep (the small plot's
		-- Fourth Tub stands 5.95 from the hotel door's wall, beside its path)
		local DOOR_DEPTH = 5
		local STAND_GAP = 1
		local PASS_GAP = 2 -- a player walks between a stand and the wash tub
		local FIGURE = 1.5 -- the builder's half width

		local function footprint(spot: SpaLayout.Spot, box: Box): Box
			local out: Box =
				{ minX = math.huge, maxX = -math.huge, minZ = math.huge, maxZ = -math.huge }
			for _, x in { box.minX, box.maxX } do
				for _, z in { box.minZ, box.maxZ } do
					local p = spot.position + SpaLayout.turn(Vector3.new(x, 0, z), spot.yaw)
					out.minX = math.min(out.minX, p.X)
					out.maxX = math.max(out.maxX, p.X)
					out.minZ = math.min(out.minZ, p.Z)
					out.maxZ = math.max(out.maxZ, p.Z)
				end
			end
			return out
		end
		-- the distance between two boxes (0 when they touch or overlap)
		local function apart(a: Box, b: Box): number
			local dx = math.max(0, a.minX - b.maxX, b.minX - a.maxX)
			local dz = math.max(0, a.minZ - b.maxZ, b.minZ - a.maxZ)
			return math.max(dx, dz)
		end
		local function overlaps(a: Box, b: Box): boolean
			return a.minX < b.maxX and b.minX < a.maxX and a.minZ < b.maxZ and b.minZ < a.maxZ
		end
		local function wallGap(box: Box, room: Box): number
			return math.min(
				box.minX - room.minX,
				room.maxX - box.maxX,
				box.minZ - room.minZ,
				room.maxZ - box.maxZ
			)
		end
		-- the clear path in front of each door that is open on the plot
		local function doorPaths(
			big: boolean,
			inside: boolean,
			room: Box,
			oneDoor: boolean
		): { [string]: Box }
			local function back(name: string, half: number): Box
				local x = (SpaLayout.plotSpotFor(name, big, inside) :: SpaLayout.Spot).position.X
				local reach = half + DOOR_SIDE
				return {
					minX = x - reach,
					maxX = x + reach,
					minZ = room.maxZ - DOOR_DEPTH,
					maxZ = room.maxZ,
				}
			end
			local paths: { [string]: Box } = {
				hotel = back("SpotGardenDoor", HOTEL_HALF),
				front = {
					minX = FRONT.minX - DOOR_SIDE,
					maxX = FRONT.maxX + DOOR_SIDE,
					minZ = room.minZ,
					maxZ = room.minZ + DOOR_DEPTH,
				},
			}
			if not oneDoor then
				paths.vip = back("SpotVipDoor", VIP_HALF)
			end
			return paths
		end
		local function builder(big: boolean, inside: boolean): { Box }
			local spot =
				SpaLayout.plotSpotFor(SpaLayout.BUILDER_SPOT, big, inside) :: SpaLayout.Spot
			local out: { Box } = {}
			for _, offset in { SpaLayout.KITTEN_OFFSET, SpaLayout.BUILDER_OFFSET } do
				local p = spot.position + SpaLayout.turn(offset, spot.yaw)
				table.insert(out, {
					minX = p.X - FIGURE,
					maxX = p.X + FIGURE,
					minZ = p.Z - FIGURE,
					maxZ = p.Z + FIGURE,
				})
			end
			return out
		end
		local NAMES = { "SpotWorkerJo", "SpotWorkerLou", "SpotWorkerSam" }
		local TUBS = { "SpotTub", "SpotStation2", "SpotStation3", "SpotStation4" }

		it(
			"stands the helpers at their own spots only with spaTidy on and the back wall's one door",
			function()
				for _, plot in PLOTS do
					local big, inside = plot.big, plot.inside
					for _, name in NAMES do
						expect(SpaLayout.standSpotFor(name, true, true, big, inside)).to.be.ok()
						expect(SpaLayout.standSpotFor(name, false, true, big, inside)).to.equal(nil)
						expect(SpaLayout.standSpotFor(name, true, false, big, inside)).to.equal(nil)
					end
					expect(SpaLayout.standSpotFor("SpotTub", true, true, big, inside)).to.equal(nil)
				end
				expect(SpaLayout.ONE_DOOR_FLAG).to.equal(
					require(game:GetService("ReplicatedStorage").Shared.HotelRules).NO_VIP_FLAG
				)
			end
		)

		it(
			"keeps every helper stand inside the walls, off the door paths, the builder and each other",
			function()
				for _, plot in PLOTS do
					local key, big, inside = plot.key, plot.big, plot.inside
					local room = ROOMS[key]
					local paths = doorPaths(big, inside, room, true)
					local figures = builder(big, inside)
					local tub = footprint(
						SpaLayout.plotSpotFor("SpotTub", big, inside) :: SpaLayout.Spot,
						TUB
					)
					local boxes: { Box } = {}
					for _, name in NAMES do
						local spot =
							SpaLayout.standSpotFor(name, true, true, big, inside) :: SpaLayout.Spot
						local box = footprint(spot, STAND)
						local line =
							`{key} {name} at ({spot.position.X}, {spot.position.Z}): wall {wallGap(
								box,
								room
							)}`
						expect(wallGap(box, room) >= WALL_GAP).to.equal(true)
						for door, path in paths do
							line ..= `, {door} door {apart(box, path)}`
							expect(overlaps(box, path)).to.equal(false)
						end
						for _, figure in figures do
							expect(apart(box, figure) >= 0.5).to.equal(true)
						end
						expect(apart(box, tub) >= PASS_GAP).to.equal(true)
						for _, other in boxes do
							expect(apart(box, other) >= STAND_GAP).to.equal(true)
						end
						table.insert(boxes, box)
						print(line)
					end
				end
			end
		)

		it(
			"keeps the wash tub and the extra tubs inside the walls and off the door paths",
			function()
				for _, plot in PLOTS do
					local key, big, inside = plot.key, plot.big, plot.inside
					local room = ROOMS[key]
					for _, name in TUBS do
						local box = footprint(
							SpaLayout.plotSpotFor(name, big, inside) :: SpaLayout.Spot,
							TUB
						)
						expect(wallGap(box, room) >= TUB_WALL_GAP).to.equal(true)
						for _, path in doorPaths(big, inside, room, false) do
							expect(overlaps(box, path)).to.equal(false)
						end
					end
				end
			end
		)

		it(
			"lines the stands up with the wash tub only with helperRow, spaTidy and the Build window on",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				local MenuRules = require(game:GetService("ReplicatedStorage").Shared.MenuRules)
				expect(table.find(LiveFlags.KEYS, SpaLayout.ROW_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.ROW_FLAG]).to.equal(true)
				expect(SpaLayout.ROW_MENU_FLAGS[1]).to.equal(MenuRules.FLAG)
				expect(SpaLayout.ROW_MENU_FLAGS[2]).to.equal(MenuRules.BUILD_FLAG)
				local all = {
					SpaLayout.ROW_FLAG,
					SpaLayout.TIDY_FLAG,
					MenuRules.FLAG,
					MenuRules.BUILD_FLAG,
				}
				expect(SpaLayout.rowOn(function(flag: string): boolean
					return table.find(all, flag) ~= nil
				end)).to.equal(true)
				for _, missing in all do
					expect(SpaLayout.rowOn(function(flag: string): boolean
						return flag ~= missing and table.find(all, flag) ~= nil
					end)).to.equal(false)
				end
				for _, plot in PLOTS do
					local tub =
						SpaLayout.plotSpotFor("SpotTub", plot.big, plot.inside) :: SpaLayout.Spot
					for _, name in NAMES do
						expect(SpaLayout.rowSpotFor(name, false, plot.big, plot.inside)).to.equal(
							nil
						)
						local spot =
							SpaLayout.rowSpotFor(name, true, plot.big, plot.inside) :: SpaLayout.Spot
						-- in line: the tub's own Z and floor, facing the street as it does
						expect(spot.position.Z).to.equal(tub.position.Z)
						expect(spot.position.Y).to.equal(tub.position.Y)
						expect(spot.yaw).to.equal(tub.yaw)
					end
					expect(SpaLayout.rowSpotFor("SpotTub", true, plot.big, plot.inside)).to.equal(
						nil
					)
				end
			end
		)

		it(
			"keeps every stand in the tub row inside the walls, off every door path, the builder, the tub and each other",
			function()
				for _, plot in PLOTS do
					local key, big, inside = plot.key, plot.big, plot.inside
					local room = ROOMS[key]
					local figures = builder(big, inside)
					local tub = footprint(
						SpaLayout.plotSpotFor("SpotTub", big, inside) :: SpaLayout.Spot,
						TUB
					)
					local boxes: { Box } = {}
					for _, name in NAMES do
						local spot = SpaLayout.rowSpotFor(name, true, big, inside) :: SpaLayout.Spot
						local box = footprint(spot, STAND)
						expect(wallGap(box, room) >= WALL_GAP).to.equal(true)
						-- the old VIP door too: the row stands clear of it whether it is walled in or not
						for _, oneDoor in { true, false } do
							for _, path in doorPaths(big, inside, room, oneDoor) do
								expect(overlaps(box, path)).to.equal(false)
							end
						end
						for _, figure in figures do
							expect(apart(box, figure) >= 0.5).to.equal(true)
						end
						expect(apart(box, tub) >= PASS_GAP).to.equal(true)
						for _, other in boxes do
							expect(apart(box, other) >= STAND_GAP).to.equal(true)
						end
						table.insert(boxes, box)
						print(
							`{key} row {name} at ({spot.position.X}, {spot.position.Z}): wall {wallGap(
								box,
								room
							)}`
						)
					end
				end
			end
		)

		it(
			"stands them where the plot models' SpotWorker markers are (issue 2325 moved the markers there)",
			function()
				-- The SpotWorker Attachments of CleanACat_Area_SpaPlot, SpaPlotBig and SpaPlotInside, in the
				-- plot frame (assets/clean-a-cat/blender/plot.py SPOTS, _big_spots; Roblox x is Blender's -x).
				-- Change these with the models and STAND_SPOTS together.
				local MARKERS: { [string]: { [string]: Vector3 } } = {
					small = {
						SpotWorkerJo = Vector3.new(-10.8, 0.5, 5.9),
						SpotWorkerLou = Vector3.new(-3.6, 0.5, 5.9),
						SpotWorkerSam = Vector3.new(3.6, 0.5, 5.9),
					},
					big = {
						SpotWorkerJo = Vector3.new(-16, 0.5, 11.8),
						SpotWorkerLou = Vector3.new(-7, 0.5, 11.8),
						SpotWorkerSam = Vector3.new(2, 0.5, 11.8),
					},
					inside = {
						SpotWorkerJo = Vector3.new(-16, 0.5, 27.8),
						SpotWorkerLou = Vector3.new(-7, 0.5, 27.8),
						SpotWorkerSam = Vector3.new(2, 0.5, 27.8),
					},
				}
				for _, plot in PLOTS do
					for _, name in NAMES do
						local spot =
							SpaLayout.standSpotFor(name, true, true, plot.big, plot.inside) :: SpaLayout.Spot
						expect((spot.position - MARKERS[plot.key][name]).Magnitude < 1e-4).to.equal(
							true
						)
						expect(spot.yaw).to.equal(0)
					end
				end
			end
		)

		it(
			"keeps the older places in the tables for a spa whose VIP door is open or spaTidy is off",
			function()
				-- the markers no longer hold these (issue 2325): SpaLayout.spot reads the tables for the three stands
				local jo = SpaLayout.plotSpotFor("SpotWorkerJo", false) :: SpaLayout.Spot
				local sam = SpaLayout.plotSpotFor("SpotWorkerSam", true) :: SpaLayout.Spot
				local lou = SpaLayout.plotSpotFor("SpotWorkerLou", true, true) :: SpaLayout.Spot
				expect(jo.position).to.equal(Vector3.new(-14.5, 0.5, 6.5))
				expect(sam.position).to.equal(Vector3.new(6.3, 0.5, 12.5))
				expect(lou.position).to.equal(Vector3.new(-0.2, 0.5, 28.5))
				for _, name in NAMES do
					expect(SpaLayout.TIDY_SHIFT[name]).to.be.ok()
				end
			end
		)

		it("fails a stand in the hotel door's frame, as Sam's stood (the check bites)", function()
			local room = ROOMS.inside
			local old = SpaLayout.plotSpotFor("SpotWorkerSam", true, true) :: SpaLayout.Spot
			local spot: SpaLayout.Spot =
				{ position = old.position + SpaLayout.TIDY_SHIFT.SpotWorkerSam, yaw = 0 }
			local box = footprint(spot, STAND)
			expect(overlaps(box, doorPaths(true, true, room, true).hotel)).to.equal(true)
			expect(wallGap(box, room) >= WALL_GAP).to.equal(false)
		end)
	end)

	describe("SpaLayout.place", function()
		it("keeps the tub where the placeholder room had it", function()
			local room = SpaLayout.place("SpotTub", false)
			local plot = SpaLayout.place("SpotTub", true)
			expect(room).to.equal(Vector3.new(0, 0, -12))
			expect(plot).to.equal(Vector3.new(0, 0.5, -12))
		end)

		it("moves plot spots by the pivot and keeps their facing", function()
			local position, yaw = SpaLayout.place("SpotSpawn", true)
			expect(position).to.equal(
				SpaLayout.PIVOT_POSITION + SpaLayout.PLOT_SPOTS.SpotSpawn.position
			)
			expect(yaw).to.equal(math.pi)
		end)

		it(
			"uses the plot's spot for one the room never had, and nil for an unknown name",
			function()
				expect(SpaLayout.place("SpotVipDoor", false)).to.equal(
					SpaLayout.PIVOT_POSITION + SpaLayout.PLOT_SPOTS.SpotVipDoor.position
				)
				expect(SpaLayout.place("SpotNowhere", true)).to.equal(nil)
			end
		)

		it("has the spots the game reads in both layouts", function()
			for _, name in { "SpotTub", "SpotSpawn", "SpotBuilder", "SpotBoard", "Tools" } do
				expect(SpaLayout.PLOT_SPOTS[name]).to.be.ok()
				expect(SpaLayout.ROOM_SPOTS[name]).to.be.ok()
			end
		end)
	end)

	describe("SpaLayout.slotPivot", function()
		it("keeps slot 1 where the single plot was and spreads the rest on both sides", function()
			local step = Vector3.new(SpaLayout.PLOT_SPACING, 0, 0)
			expect(SpaLayout.slotPivot(1)).to.equal(SpaLayout.PIVOT_POSITION)
			expect(SpaLayout.slotPivot(2)).to.equal(SpaLayout.PIVOT_POSITION + step)
			expect(SpaLayout.slotPivot(3)).to.equal(SpaLayout.PIVOT_POSITION - step)
			expect(SpaLayout.slotPivot(4)).to.equal(SpaLayout.PIVOT_POSITION + step * 2)
		end)

		it("gives every slot its own pivot", function()
			local seen: { [string]: boolean } = {}
			for slot = 1, SpaLayout.PLOT_COUNT do
				local key = tostring(SpaLayout.slotPivot(slot))
				expect(seen[key]).to.equal(nil)
				seen[key] = true
			end
		end)

		it("moves a plot spot with its slot", function()
			local one = SpaLayout.place("SpotTub", true, 1)
			local two = SpaLayout.place("SpotTub", true, 2)
			expect(two).to.equal((one :: Vector3) + Vector3.new(SpaLayout.PLOT_SPACING, 0, 0))
		end)
	end)

	describe("SpaLayout.PROPS", function()
		it("puts every prop on a plot spot, under its own name", function()
			local seen: { [string]: boolean } = {}
			for _, prop in SpaLayout.PROPS do
				expect(SpaLayout.PLOT_SPOTS[prop.spot]).to.be.ok()
				expect(seen[prop.name]).to.equal(nil)
				seen[prop.name] = true
				expect(string.sub(prop.asset, 1, 15)).to.equal("CleanACat_Prop_")
			end
			for index = 1, 4 do
				expect(seen[`Cushion{index}`]).to.equal(true)
			end
		end)
	end)

	describe("SpaLayout.lineName", function()
		it("names listed spots in a line", function()
			local name, past = SpaLayout.lineName("SpotQueue", 2, true)
			expect(name).to.equal("SpotQueue2")
			expect(past).to.equal(0)
		end)

		it("goes on past the last spot, one step at a time", function()
			local name, past, before = SpaLayout.lineName("SpotQueue", 5, true)
			expect(name).to.equal("SpotQueue3")
			expect(past).to.equal(2)
			expect(before).to.equal("SpotQueue2")
		end)

		it("has a spot for every window cushion in both layouts", function()
			for _, onPlot in { true, false } do
				local name, past = SpaLayout.lineName("SpotWindow", 4, onPlot)
				expect(name).to.equal("SpotWindow4")
				expect(past).to.equal(0)
			end
		end)
	end)

	describe("SpaLayout with the big spa (bigSpa)", function()
		it("is the small spa until PlotService says it placed the big one", function()
			expect(SpaLayout.big()).to.equal(false)
			expect(SpaLayout.spacing()).to.equal(SpaLayout.PLOT_SPACING)
			expect(SpaLayout.spacingFor(true)).to.equal(SpaLayout.BIG_PLOT_SPACING)
			-- (wideStreet, issue 887) much further apart, only on the big street
			expect(SpaLayout.wide()).to.equal(false)
			expect(SpaLayout.spacingFor(true, true)).to.equal(SpaLayout.WIDE_PLOT_SPACING)
			expect(SpaLayout.spacingFor(false, true)).to.equal(SpaLayout.PLOT_SPACING)
			expect(SpaLayout.WIDE_PLOT_SPACING >= SpaLayout.BIG_PLOT_SPACING * 1.4).to.equal(true)
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.WIDE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.WIDE_FLAG]).to.equal(true)
			expect(SpaLayout.plotSpot("SpotBoard")).to.equal(SpaLayout.PLOT_SPOTS.SpotBoard)
			expect(SpaLayout.plotSpot("SpotCounter1")).to.equal(nil)
		end)

		it("moves only the big plot's own spots and keeps the rest", function()
			expect(SpaLayout.plotSpotFor("SpotBoard", true)).to.equal(SpaLayout.BIG_SPOTS.SpotBoard)
			expect(SpaLayout.plotSpotFor("SpotSpawn", true)).to.equal(
				SpaLayout.PLOT_SPOTS.SpotSpawn
			)
			-- issue 1527: the big spa's first three tubs and the Tools board stand 3 studs further from the counter
			-- than the small spa's, each at the same X and turn
			for _, name in { "SpotTub", "SpotStation2", "SpotStation3" } do
				local big = SpaLayout.plotSpotFor(name, true) :: SpaLayout.Spot
				local small = SpaLayout.PLOT_SPOTS[name]
				expect(big).to.equal(SpaLayout.BIG_SPOTS[name])
				expect(big.position.X).to.equal(small.position.X)
				expect(big.position.Z).to.equal(small.position.Z + 3)
				expect(big.yaw).to.equal(small.yaw)
				expect(SpaLayout.plotSpotFor(name, false)).to.equal(small)
			end
			expect(SpaLayout.BIG_SPOTS.Tools.position.Z).to.equal(
				SpaLayout.BIG_SPOTS.SpotStation2.position.Z
			)
			expect(SpaLayout.plotSpotFor("SpotBench4", true)).to.equal(nil)
			expect(SpaLayout.plotSpotFor("SpotBench4", false)).to.be.ok()
			expect(SpaLayout.plotSpotFor("SpotCounter1", true)).to.be.ok()
		end)

		it("has six counter places 3.2 apart, each cat in front of its customer", function()
			for index = 1, 6 do
				local stand = SpaLayout.BIG_SPOTS[`SpotCounter{index}`]
				local cat = SpaLayout.BIG_SPOTS[`SpotCounterCat{index}`]
				expect(stand).to.be.ok()
				expect(cat).to.be.ok()
				expect(cat.position.X).to.equal(stand.position.X)
				expect(cat.position.Z > stand.position.Z).to.equal(true) -- inside, toward the room
				-- (counterCrate) the set-down carrier between them, its gate clear of the sitting cat
				local crate = SpaLayout.BIG_SPOTS[`SpotCounterCrate{index}`]
				expect(crate).to.be.ok()
				expect(crate.position.X).to.equal(stand.position.X)
				expect(crate.position.Z > stand.position.Z and crate.position.Z < cat.position.Z).to.equal(
					true
				)
				if index > 1 then
					local before = SpaLayout.BIG_SPOTS[`SpotCounter{index - 1}`]
					expect(math.abs(stand.position.X - before.position.X - 3.2) < 1e-6).to.equal(
						true
					)
				end
			end
		end)

		it(
			"keeps the Tools board's buy prompts out of reach of every counter place (issue 908)",
			function()
				local ToolRules = require(game:GetService("ReplicatedStorage").Shared.ToolRules)
				local tools = SpaLayout.plotSpotFor("Tools", true)
				expect(tools).to.be.ok()
				for index = 1, 6 do
					for _, name in { `SpotCounter{index}`, `SpotCounterCat{index}` } do
						local spot = SpaLayout.BIG_SPOTS[name]
						local d = (spot.position - (tools :: any).position) * Vector3.new(1, 0, 1)
						expect(d.Magnitude > ToolRules.PROMPT_REACH + 4).to.equal(true)
					end
				end
			end
		)

		it("keeps a window cushion for every resident and every prop's spot", function()
			for index = 1, 4 do
				expect(SpaLayout.plotSpotFor(`SpotWindow{index}`, true)).to.be.ok()
			end
			for _, prop in SpaLayout.PROPS do
				if not SpaLayout.BIG_SKIPS_PROPS[prop.name] then
					expect(SpaLayout.plotSpotFor(prop.spot, true)).to.be.ok()
				end
			end
		end)
	end)

	describe("SpaLayout.tubTurn (tubTapFar, issue 1877)", function()
		local function only(...: string): (string) -> boolean
			local on: { [string]: boolean } = {}
			for _, key in { ... } do
				on[key] = true
			end
			return function(key: string): boolean
				return on[key] == true
			end
		end

		it("is off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.TAP_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.TAP_FLAG]).to.equal(true)
		end)

		it("turns the tub half round for spawnView, and not at all with tubTapFar", function()
			expect(SpaLayout.tubTurn(only())).to.equal(0)
			expect(SpaLayout.tubTurn(only(SpaLayout.VIEW_FLAG))).to.equal(math.pi)
			expect(SpaLayout.tubTurn(only(SpaLayout.VIEW_FLAG, SpaLayout.TAP_FLAG))).to.equal(0)
			expect(SpaLayout.tubTurn(only(SpaLayout.TAP_FLAG))).to.equal(0)
		end)
	end)

	describe("SpaLayout without the tip jar (issue 2311)", function()
		it("places no tip jar and has no spot for one", function()
			for _, entry in SpaLayout.PROPS do
				expect(entry.name).never.to.equal("TipJar")
				expect(entry.spot).never.to.equal("SpotTipJar")
			end
			expect(SpaLayout.plotSpotFor("SpotTipJar", false)).to.equal(nil)
			expect(SpaLayout.plotSpotFor("SpotTipJar", true)).to.equal(nil)
			expect(SpaLayout.plotSpotFor("SpotTipJar", true, true)).to.equal(nil)
			expect((SpaLayout :: any).propAsset).to.equal(nil)
		end)
	end)

	describe("SpaLayout spaInside (issue 1890)", function()
		local function inside(name: string): SpaLayout.Spot
			return SpaLayout.plotSpotFor(name, true, true) :: SpaLayout.Spot
		end

		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-4
		end

		it("is behind its own switch, off by default", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.INSIDE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.INSIDE_FLAG]).to.equal(true)
		end)

		it(
			"has the wall counter behind its own switch, with its places from the side wall",
			function()
				local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
				expect(table.find(LiveFlags.KEYS, SpaLayout.COUNTER_WALL_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.COUNTER_WALL_FLAG]).to.equal(true)
				local wall = SpaLayout.WALL_SPOTS
				-- the check-in place is the one at the wall (x 24), each place 4.2 further into the room
				expect(near(wall.SpotPickup.position.X, 21.9)).to.equal(true)
				expect(near(wall.SpotCounter1.position.X, 17.7)).to.equal(true)
				expect(near(wall.SpotCounter6.position.X, -3.3)).to.equal(true)
				for place = 1, 6 do
					local stand = wall[`SpotCounter{place}`]
					local cat = wall[`SpotCounterCat{place}`]
					local crate = wall[`SpotCounterCrate{place}`]
					expect(cat.position.X).to.equal(stand.position.X)
					expect(crate.position.X).to.equal(stand.position.X)
					-- same depth and height as the room's own counter, so the lobby and the wash floor are as they were
					expect(stand.position.Z).to.equal(
						SpaLayout.INSIDE_SPOTS.SpotCounter1.position.Z
					)
					expect(cat.position.Y).to.equal(
						SpaLayout.INSIDE_SPOTS.SpotCounterCat1.position.Y
					)
					expect(cat.position.Z).to.equal(
						SpaLayout.INSIDE_SPOTS.SpotCounterCat1.position.Z
					)
				end
				-- a tier stands at the middle of the counter it covers: the check-in place and 4, 5, 6 and 6 places
				expect(near(wall.SpotCounterWall1.position.X, 13.5)).to.equal(true)
				expect(near(wall.SpotCounterWall2.position.X, 11.4)).to.equal(true)
				expect(near(wall.SpotCounterWall3.position.X, 9.3)).to.equal(true)
				expect(near(wall.SpotCounterWall4.position.X, 9.3)).to.equal(true)
			end
		)

		it("takes the room's own spots, then the big plot's, then the small plot's", function()
			expect(inside("SpotCounter1")).to.equal(SpaLayout.INSIDE_SPOTS.SpotCounter1)
			-- the window seats are where the big plot has them, and the opening is where every plot has it
			expect(SpaLayout.plotSpotFor("SpotStray", true, false)).to.equal(
				SpaLayout.BIG_SPOTS.SpotStray
			)
			expect(inside("SpotOpening")).to.equal(SpaLayout.PLOT_SPOTS.SpotOpening)
			expect(SpaLayout.plotSpotFor("SpotCounter1", false, false)).to.equal(nil)
		end)

		it("stands the whole spa 16 studs back, which leaves the lobby", function()
			for _, name in { "SpotTub", "SpotSpawn", "SpotStation2", "SpotStation3" } do
				local big = SpaLayout.plotSpotFor(name, true) :: SpaLayout.Spot
				expect(inside(name).position.X).to.equal(big.position.X)
				expect(near(inside(name).position.Z, big.position.Z + 16)).to.equal(true)
			end
			for place = 1, 6 do
				local big = SpaLayout.plotSpotFor(`SpotCounter{place}`, true) :: SpaLayout.Spot
				expect(near(inside(`SpotCounter{place}`).position.Z, big.position.Z + 16)).to.equal(
					true
				)
			end
		end)

		it("puts the counter, the seats and the standing places inside the front wall", function()
			local wall = inside(SpaLayout.DOOR_SPOT).position.Z
			local tub = inside("SpotTub").position.Z
			for _, name in
				{
					"SpotCounter1",
					"SpotCounter6",
					"SpotPickup",
					"SpotWaitSeats",
					"SpotLobbyWait1",
					"SpotLobbyWait3",
					"SpotRug",
				}
			do
				local z = inside(name).position.Z
				expect(z > wall).to.equal(true) -- inside the door
				expect(z < tub).to.equal(true) -- in front of the wash floor
			end
		end)

		it("seats the counter's cats on the top, in front of their owners", function()
			for place = 1, 6 do
				local stands = inside(`SpotCounter{place}`)
				local cat = inside(`SpotCounterCat{place}`)
				expect(cat.position.X).to.equal(stands.position.X)
				expect(cat.position.Z > stands.position.Z).to.equal(true)
				expect(cat.position.Y > stands.position.Y + 2).to.equal(true)
			end
		end)

		it("keeps the pickup end at the counter, past place 1", function()
			local pickup = inside("SpotPickup")
			local first = inside("SpotCounter1")
			expect(pickup.position.Z).to.equal(first.position.Z)
			expect(pickup.position.X < first.position.X).to.equal(true)
			expect(inside("SpotPickupCat").position.Z).to.equal(
				inside("SpotCounterCat1").position.Z
			)
		end)

		it("faces the door into the room, so a walk in and out goes through it", function()
			local door = inside(SpaLayout.DOOR_SPOT)
			expect(door.yaw).to.equal(math.pi)
			-- the door is in the front wall, under its sign
			expect(door.position.X).to.equal(inside("SpotDoorSign").position.X)
			expect(door.position.Z).to.equal(inside("SpotDoorSign").position.Z)
		end)
	end)

	describe("SpaLayout townRing (issue 2047)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.RING_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.RING_FLAG]).to.equal(true)
		end)

		it("keeps slot 1 where the street has it, facing the same way", function()
			local pivot, yaw = SpaLayout.slotPose(1, true)
			expect((pivot - SpaLayout.PIVOT_POSITION).Magnitude < 1e-6).to.equal(true)
			expect(yaw).to.equal(0)
		end)

		it("puts every plot on the ring, its street side facing the fountain", function()
			for slot = 1, SpaLayout.PLOT_COUNT do
				local pivot, yaw = SpaLayout.slotPose(slot, true)
				local out = pivot - SpaLayout.RING_CENTRE
				expect(math.abs(out.Magnitude - SpaLayout.RING_RADIUS) < 1e-6).to.equal(true)
				expect(math.abs(out.Y) < 1e-6).to.equal(true)
				-- the plot's -Z, turned, points at the centre
				local front = SpaLayout.turn(Vector3.new(0, 0, -1), yaw)
				expect((front + out.Unit).Magnitude < 1e-6).to.equal(true)
			end
		end)

		it("goes clockwise seen from above: slot 2 to the west, slot 4 north", function()
			expect(SpaLayout.slotPose(2, true).X < SpaLayout.RING_CENTRE.X).to.equal(true)
			expect(SpaLayout.slotPose(4, true).Z < SpaLayout.RING_CENTRE.Z).to.equal(true)
			expect(SpaLayout.slotPose(6, true).X > SpaLayout.RING_CENTRE.X).to.equal(true)
		end)

		it("leaves the street's plots unturned with the ring off", function()
			for slot = 1, SpaLayout.PLOT_COUNT do
				local pivot, yaw = SpaLayout.slotPose(slot, false)
				expect(pivot).to.equal(SpaLayout.slotPivot(slot))
				expect(yaw).to.equal(0)
			end
		end)

		it("turns a plot spot a quarter round the way CFrame.Angles does", function()
			local v = SpaLayout.turn(Vector3.new(1, 2, 0), math.pi / 2)
			expect((v - Vector3.new(0, 2, -1)).Magnitude < 1e-6).to.equal(true)
		end)
	end)

	describe("SpaLayout townWinter (issue 2232)", function()
		it("ships behind a switch that starts off", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, SpaLayout.WINTER_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[SpaLayout.WINTER_FLAG]).to.equal(true)
			expect(SpaLayout.WINTER_ASSET).to.equal("CleanACat_Area_TownWinter")
		end)

		it(
			"dresses only the placed ring, only inside its dates and while both switches are on",
			function()
				local function all(_key: string): boolean
					return true
				end
				local function noWinter(key: string): boolean
					return key ~= SpaLayout.WINTER_FLAG
				end
				local function noRing(key: string): boolean
					return key ~= SpaLayout.RING_FLAG
				end
				local inside = SpaLayout.WINTER_START + 3600
				expect(SpaLayout.winterOn(true, all, inside)).to.equal(true)
				expect(SpaLayout.winterOn(false, all, inside)).to.equal(false) -- the street
				expect(SpaLayout.winterOn(true, noWinter, inside)).to.equal(false)
				expect(SpaLayout.winterOn(true, noRing, inside)).to.equal(false)
			end
		)

		it("keeps its own dates: on from Dec 8, off at Jan 4 00:00 UTC (issue 2331)", function()
			local function all(_key: string): boolean
				return true
			end
			local start, finish = SpaLayout.WINTER_START, SpaLayout.WINTER_FINISH
			expect(start).to.equal(1796688000) -- Tue 2026-12-08 00:00 UTC
			expect(finish).to.equal(1799020800) -- Mon 2027-01-04 00:00 UTC
			expect(SpaLayout.winterOn(true, all, start - 1)).to.equal(false)
			expect(SpaLayout.winterOn(true, all, start)).to.equal(true)
			expect(SpaLayout.winterOn(true, all, finish - 1)).to.equal(true)
			expect(SpaLayout.winterOn(true, all, finish)).to.equal(false) -- the window end takes the look away
			expect(SpaLayout.winterDates(finish + 86400)).to.equal(false)
		end)

		it(
			"stands before Winter Bells starts and ends with it, without christmasEvent (issue 2331)",
			function()
				local ChristmasRules =
					require(game:GetService("ReplicatedStorage").Shared.ChristmasRules)
				local function noEvent(key: string): boolean
					return key ~= ChristmasRules.FLAG
				end
				local beforeBells = ChristmasRules.START - 1 -- Sat 2026-12-12 14:59:59 UTC
				expect(ChristmasRules.running(true, beforeBells)).to.equal(false) -- Bells, shop and advent still wait
				expect(SpaLayout.winterOn(true, noEvent, beforeBells)).to.equal(true)
				expect(SpaLayout.WINTER_START < ChristmasRules.START).to.equal(true)
				expect(SpaLayout.WINTER_FINISH).to.equal(ChristmasRules.FINISH)
			end
		)

		it("takes away only the fountain's own pieces under the tree (issue 3913)", function()
			expect(#SpaLayout.WINTER_COVERED).to.equal(7)
			for _, seen in { "_Square", "_Greenery", "_Flowers", "_Glow", "_Barrier" } do
				expect(table.find(SpaLayout.WINTER_COVERED, seen)).to.equal(nil)
			end
			local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
			local town = if assets then assets:FindFirstChild(SpaLayout.RING_ASSET) else nil
			if town then
				for _, ending in SpaLayout.WINTER_COVERED do
					local piece = town:FindFirstChild(SpaLayout.RING_ASSET .. ending)
					expect(piece).to.be.ok()
					expect((piece :: Instance):FindFirstChild(SpaLayout.FOUNTAIN_SPOT, true)).to.equal(
						nil
					)
				end
			end
		end)
	end)
end
