--!strict
return function()
	local TownPropRules = require(game:GetService("ReplicatedStorage").Shared.TownPropRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local TownMapRules = require(game:GetService("ReplicatedStorage").Shared.TownMapRules)

	describe("TownPropRules (townRing, issue 2127)", function()
		it("puts every station on the map behind a switch that starts off", function()
			local onMap = 0
			for _, prop in TownPropRules.PROPS do
				if prop.offMap then
					expect(table.find(TownMapRules.STATIONS, prop.station)).to.equal(nil)
				else
					expect(table.find(TownMapRules.STATIONS, prop.station)).to.be.ok()
					onMap += 1
				end
				expect(table.find(LiveFlags.KEYS, prop.flag)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[prop.flag]).to.equal(true)
			end
			expect(onMap).to.equal(#TownMapRules.STATIONS)
		end)

		it(
			"stands the advent board only with advent and christmasEvent on, with one box to bump into",
			function()
				local function adventOnly(key: string): boolean
					return key == "advent"
				end
				local function both(key: string): boolean
					return key == "advent" or key == "christmasEvent"
				end
				expect(#TownPropRules.wanted(true, adventOnly)).to.equal(0)
				expect(#TownPropRules.wanted(false, both)).to.equal(0)
				local some = TownPropRules.wanted(true, both)
				expect(#some).to.equal(1)
				expect(some[1].station).to.equal("Advent")
				expect(some[1].asset).to.equal("CleanACat_Prop_AdventBoard")
				expect(some[1].offMap).to.equal(true)
				local block = some[1].block
				expect(block).to.be.ok()
				if block then
					-- the board is 11.7 wide and 18 tall from the ground at its pivot; the box stands on the ground
					expect(block.size.Y).to.equal(18)
					expect(block.at.Y - block.size.Y / 2).to.equal(0)
					expect(block.size.X <= 12).to.equal(true)
				end
			end
		)

		it(
			"stands the feedback mailbox only with feedback on too, beside the Stall's spot until the model has its own",
			function()
				local function mailboxOnly(key: string): boolean
					return key == "feedbackMailbox"
				end
				local function both(key: string): boolean
					return key == "feedbackMailbox" or key == "feedback"
				end
				expect(#TownPropRules.wanted(true, mailboxOnly)).to.equal(0)
				local some = TownPropRules.wanted(true, both)
				expect(#some).to.equal(1)
				expect(some[1].station).to.equal("Feedback")
				-- (CFrame is not in the test runner, so the frames here are stand-ins; the move itself is one line)
				local own: any = { name = "own" }
				expect(TownPropRules.spotFrame("Feedback", function(name: string): CFrame?
					return if name == "Spot_Feedback" then own else nil
				end)).to.equal(own)
				expect(some[1].asset).to.equal("CleanACat_Prop_FeedbackMailbox")
				expect((TownPropRules :: any).FALLBACK).to.equal(nil)
				expect(TownPropRules.spotFrame("Feedback", function(name: string): CFrame?
					return if name == "Spot_Stall" then own else nil
				end)).to.equal(nil)
			end
		)

		it("stands nothing off the ring and only the props whose switch is on", function()
			local function all(_key: string): boolean
				return true
			end
			local function boardsOnly(key: string): boolean
				return key == "townBoards"
			end
			expect(#TownPropRules.wanted(false, all)).to.equal(0)
			expect(#TownPropRules.wanted(true, all)).to.equal(#TownPropRules.PROPS)
			local some = TownPropRules.wanted(true, boardsOnly)
			expect(#some).to.equal(1)
			expect(some[1].station).to.equal("Leaderboards")
		end)

		it(
			"stands the four board row while topSupporters is on, the three board row otherwise (issue 2415)",
			function()
				local boards: TownPropRules.Prop? = nil
				for _, prop in TownPropRules.PROPS do
					local swap = prop.swap
					local under = prop.asset
					while swap do -- (issue 4054) and every swap over a swap
						expect(table.find(LiveFlags.KEYS, swap.flag)).to.be.ok()
						expect(LiveFlags.OFF_BY_DEFAULT[swap.flag]).to.equal(true)
						expect(swap.asset ~= under).to.equal(true)
						expect(TownPropRules.bodyOf(swap.asset)).to.be.ok()
						under = swap.asset
						swap = swap.over
					end
					if prop.station == "Leaderboards" then
						boards = prop
					end
				end
				expect(boards).to.be.ok()
				if boards then
					local function boardsOnly(key: string): boolean
						return key == "townBoards"
					end
					local function withSupporters(key: string): boolean
						return key == "townBoards" or key == "topSupporters"
					end
					expect(TownPropRules.assetOf(boards, boardsOnly)).to.equal(
						"CleanACat_Prop_Leaderboards"
					)
					expect(TownPropRules.assetOf(boards, withSupporters)).to.equal(
						"CleanACat_Prop_LeaderboardsWide"
					)
					-- Top Supporters alone does not stand the row: the supporters keep their own stand then
					local function supportersOnly(key: string): boolean
						return key == "topSupporters"
					end
					for _, prop in TownPropRules.wanted(true, supportersOnly) do
						expect(prop.station ~= "Leaderboards").to.equal(true)
					end
				end
				-- a prop with no swap always stands as its own asset
				for _, prop in TownPropRules.PROPS do
					if prop.swap == nil then
						expect(TownPropRules.assetOf(prop, function(_key: string): boolean
							return true
						end)).to.equal(prop.asset)
					end
				end
			end
		)

		it("starts a new customer up the path nearest their pavement, at its height", function()
			local joins = { [1] = Vector3.new(58, 0.4, 100), [2] = Vector3.new(116, 0.4, 0) }
			local ins = { [1] = Vector3.new(167, 0.4, 289), [2] = Vector3.new(334, 0.4, 0) }
			local entry, join = TownPropRules.entry(Vector3.new(110, 1, 10), joins, ins)
			expect(join).to.equal(Vector3.new(116, 1, 0))
			expect(entry).to.equal(Vector3.new(116 + TownPropRules.PATH_LEAD, 1, 0))
		end)

		it("skips a path missing an end and gives nothing with no paths", function()
			local joins = { [1] = Vector3.new(58, 0, 100), [2] = Vector3.new(116, 0, 0) }
			local ins = { [1] = Vector3.new(167, 0, 289) }
			local _, join = TownPropRules.entry(Vector3.new(110, 0, 10), joins, ins)
			expect(join).to.equal(Vector3.new(58, 0, 100))
			local none = TownPropRules.entry(Vector3.new(0, 0, 0), {}, {})
			expect(none).to.equal(nil)
		end)

		it(
			"picks the Winter townsfolk while the winter town stands and the normal ones otherwise (issue 2364)",
			function()
				for _, name in TownPropRules.WINTER_TOWNSFOLK do
					expect(TownPropRules.winterLook(name, true)).to.equal(name .. "Winter")
					expect(TownPropRules.winterLook(name, false)).to.equal(name)
				end
				expect(TownPropRules.winterLook("Sunny", true)).to.equal("Sunny")
				expect(TownPropRules.winterLook("Kit", true)).to.equal("Kit")
			end
		)
		it(
			"spreads the mailbox and advent board, rings round each body, a name each (stationLayout, issue 2567)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[TownPropRules.LAYOUT_FLAG]).to.equal(true)
				-- a town like the model's: Stall due west, Board due east, the fountain at the middle
				local centre = Vector3.new(10, 2, -20)
				local function at(x: number, z: number): Vector3
					return centre + Vector3.new(x, 0, z)
				end
				local spots: { [string]: Vector3 } = {
					Stall = at(-52, 0),
					Board = at(52, 0),
					EventBooth = at(-26, -45.0333),
					Codes = at(26, -45.0333),
					Leaderboards = at(-26, 45.0333),
					Gift = at(26, 45.0333),
				}
				local function flat(p: Vector3, q: Vector3): number
					return Vector3.new(p.X - q.X, 0, p.Z - q.Z).Magnitude
				end
				local function spread(station: string): Vector3
					local moved = TownPropRules.SPREAD[station]
					return TownPropRules.spreadPoint(
						spots[moved.from],
						centre,
						moved.turn,
						moved.radius
					)
				end
				local feedback, advent = spread("Feedback"), spread("Advent")
				-- 36 studs out, on spa 3's and spa 4's bearings, at the spots' height
				local fx, fz = TownMapRules.ringPoint(TownMapRules.spaAngle(3), 36)
				expect(flat(feedback, centre + Vector3.new(fx, 0, fz)) < 0.01).to.equal(true)
				local ax, az = TownMapRules.ringPoint(TownMapRules.spaAngle(4), 36)
				expect(flat(advent, centre + Vector3.new(ax, 0, az)) < 0.01).to.equal(true)
				expect(math.abs(feedback.Y - centre.Y) < 1e-6).to.equal(true)
				-- every station at least 25 studs from every other
				spots.Feedback = feedback
				spots.Advent = advent
				local placed: { Vector3 } = {}
				for _, prop in TownPropRules.PROPS do
					local spot = spots[prop.station]
					expect(spot).to.be.ok()
					table.insert(placed, spot)
				end
				for i = 1, #placed do
					for j = i + 1, #placed do
						expect(flat(placed[i], placed[j]) >= 25).to.equal(true)
					end
				end
				-- every prop has a body, a ring round it and a name
				for _, prop in TownPropRules.PROPS do
					local body = TownPropRules.bodyOf(prop.asset)
					expect(body).to.be.ok()
					local radius = TownPropRules.ringRadius(prop.asset) :: number
					local b = body :: TownPropRules.Body
					expect(radius > b.size.Z / 2 + 2).to.equal(true)
					expect(radius > b.size.X / 2).to.equal(true)
					expect(type(TownPropRules.TITLES[prop.station])).to.equal("string")
					expect(#TownPropRules.TITLES[prop.station] <= 16).to.equal(true)
				end
				expect(TownPropRules.ringRadius("CleanACat_Prop_Unknown")).to.equal(nil)
				expect(
					(TownPropRules.bodyOf("CleanACat_Prop_GroupStand") :: TownPropRules.Body).bump
				).to.equal(false)
				-- the map's mailbox pin follows it onto spa 3's bearing
				local index = table.find(TownMapRules.STATIONS, "Feedback") :: number
				local px, pz = TownMapRules.pinPoint(index, true)
				local ex, ez =
					TownMapRules.ringPoint(TownMapRules.spaAngle(3), TownMapRules.SPREAD_PIN_RADIUS)
				expect(math.abs(px - ex) < 1e-6 and math.abs(pz - ez) < 1e-6).to.equal(true)
			end
		)
		it(
			"stands the mailbox and advent board beside the walks, clear of them and of their neighbours (standsAside, issue 3307)",
			function()
				expect(LiveFlags.OFF_BY_DEFAULT[TownPropRules.ASIDE_FLAG]).to.equal(true)
				local centre = Vector3.new(10, 2, -20)
				local spots: { [string]: Vector3 } = {}
				for index, station in
					{ "Leaderboards", "Stall", "EventBooth", "Codes", "Board", "Gift" }
				do
					local x, z = TownMapRules.ringPoint(TownMapRules.stationAngle(index), 52)
					spots[station] = centre + Vector3.new(x, 0, z)
				end
				-- a body's middle on the floor, for a prop whose pivot is at `pivot` and whose front faces the fountain
				local function middleOf(pivot: Vector3, body: TownPropRules.Body): Vector3
					local inward = Vector3.new(centre.X - pivot.X, 0, centre.Z - pivot.Z).Unit
					local right = Vector3.new(-inward.Z, 0, inward.X)
					return pivot - inward * body.at.Z + right * body.at.X - centre
				end
				local function bodyFor(station: string): TownPropRules.Body
					for _, each in TownPropRules.PROPS do
						if each.station == station then
							return TownPropRules.bodyOf(each.asset) :: TownPropRules.Body
						end
					end
					error(`no prop for {station}`)
				end
				local walkHalf, stripeHalf, paving = 10, 3, 60
				local count = 0
				for station, moved in TownPropRules.ASIDE do
					count += 1
					-- only the two stationLayout moved, each beside the station it was spread from
					expect(TownPropRules.SPREAD[station].from).to.equal(moved.from)
					local body, other = bodyFor(station), bodyFor(moved.from)
					local pivot = TownPropRules.spreadPoint(
						spots[moved.from],
						centre,
						moved.turn,
						moved.radius
					)
					-- at the spots' height, its back on the paving
					expect(math.abs(pivot.Y - centre.Y) < 1e-6).to.equal(true)
					expect(moved.radius + body.at.Z + body.size.Z / 2 < paving).to.equal(true)
					-- its body is off every spa walk's paw stripe and all but a stud of the walk's width
					local middle = middleOf(pivot, body)
					local nearest = math.huge
					for slot = 1, 6 do
						local x, z = TownMapRules.ringPoint(TownMapRules.spaAngle(slot), 1)
						if middle.X * x + middle.Z * z > 0 then
							nearest = math.min(nearest, math.abs(middle.X * z - middle.Z * x))
						end
					end
					local edge = nearest - body.size.X / 2
					expect(edge > stripeHalf + 5).to.equal(true)
					expect(edge > walkHalf - 1).to.equal(true)
					-- and at least 4 studs of floor show between it and its neighbour's body
					local next = middleOf(spots[moved.from], other)
					local between = Vector3.new(middle.X - next.X, 0, middle.Z - next.Z).Magnitude
					expect(between - body.size.X / 2 - other.size.X / 2 >= 4).to.equal(true)
				end
				expect(count).to.equal(2)
			end
		)
		it(
			"ringFront: each stand's ring lies clear in front of its body, so the picture in its middle is inside the ring",
			function()
				expect(TownPropRules.FRONT_FLAG).to.equal("ringFront")
				expect(TownPropRules.FRONT_RADIUS >= 5.6).to.equal(true)
				for asset, body in TownPropRules.BODIES do
					local offset = TownPropRules.frontOffset(asset) :: number
					-- the body's front is size.Z / 2 - at.Z out along -Z; the near rim stays FRONT_GAP past it
					local front = body.size.Z / 2 - body.at.Z
					expect(math.abs(offset - (math.max(front, 0) + TownPropRules.FRONT_GAP)) < 1e-6).to.equal(
						true
					)
					expect(offset >= TownPropRules.FRONT_GAP).to.equal(true)
					-- the picture (StandRing's 0.42 of the ring's width) round the middle never reaches the body
					local middle = offset + TownPropRules.FRONT_RADIUS
					expect(middle - TownPropRules.FRONT_RADIUS * 0.42 > front).to.equal(true)
				end
				expect(TownPropRules.frontOffset("CleanACat_Prop_Unknown")).to.equal(nil)
			end
		)
		it(
			"ringFront: the moved stands keep every ring off the spa walks and apart (Review-QA, PR 3533)",
			function()
				-- the town's own spots (CleanACat_Area_TownRing), fountain at the origin; walks are 20 studs wide on the spa
				-- bearings, every 60 degrees from +Z
				local spots: { [string]: Vector3 } = {
					Board = Vector3.new(52, 0, 0),
					EventBooth = Vector3.new(-26, 0, -45),
					Stall = Vector3.new(-52, 0, 0),
				}
				local assets: { [string]: string } = {
					Feedback = "CleanACat_Prop_FeedbackMailbox",
					EventBooth = "CleanACat_Prop_EventBooth",
					Advent = "CleanACat_Prop_AdventBoard",
					Stall = "CleanACat_Prop_TravelStall",
					Board = "CleanACat_Prop_IdeasBoard",
				}
				local radius = TownPropRules.FRONT_RADIUS
				local rings: { [string]: Vector3 } = {}
				for station, asset in assets do
					local moved = TownPropRules.FRONT_SPOTS[station]
					local at = if moved
						then TownPropRules.spreadPoint(
							spots[moved.from],
							Vector3.zero,
							moved.turn,
							moved.radius
						)
						else spots[station]
					local inward = -Vector3.new(at.X, 0, at.Z).Unit
					local middle = at
						+ inward * ((TownPropRules.frontOffset(asset) :: number) + radius)
					rings[station] = middle
					local bearing = math.atan2(middle.X, middle.Z)
					for k = 0, 5 do
						local off = bearing - k * math.pi / 3
						if math.cos(off) > 0 then
							-- the rim stays outside the walk's 10 stud half width
							local lateral = middle.Magnitude * math.abs(math.sin(off))
							expect(lateral - radius >= 10.4).to.equal(true)
						end
					end
					-- the stand stays on the paving (radius under 58)
					expect(at.Magnitude < 58).to.equal(true)
				end
				expect((rings.Advent - rings.EventBooth).Magnitude >= 2 * radius + 1).to.equal(true)
				expect((rings.Feedback - rings.Stall).Magnitude >= 2 * radius + 1).to.equal(true)
				expect((rings.Feedback - rings.Board).Magnitude >= 2 * radius + 1).to.equal(true)
				expect(TownPropRules.FRONT_SPOTS.Stall).to.equal(nil) -- its buy is range checked from Spot_Stall
			end
		)
		it(
			"ringBack: the stands step back and every ring stays off the road round the fountain (issue 3598)",
			function()
				expect(TownPropRules.BACK_FLAG).to.equal("ringBack")
				expect(table.find(LiveFlags.KEYS, TownPropRules.BACK_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[TownPropRules.BACK_FLAG]).to.equal(true)
				-- the town's own spots, fountain at the origin; walks 20 studs wide every 60 degrees from +Z
				local spots: { [string]: Vector3 } = {
					Board = Vector3.new(52, 0, 0),
					EventBooth = Vector3.new(-26, 0, -45),
					Codes = Vector3.new(26, 0, -45),
					Stall = Vector3.new(-52, 0, 0),
					Gift = Vector3.new(26, 0, 45.0333),
				}
				local assets: { [string]: string } = {
					Feedback = "CleanACat_Prop_FeedbackMailbox",
					EventBooth = "CleanACat_Prop_EventBooth",
					Advent = "CleanACat_Prop_AdventBoard",
					Stall = "CleanACat_Prop_TravelStall",
					Codes = "CleanACat_Prop_CodeStall",
					Gift = "CleanACat_Prop_FreePetStand",
				}
				local rings: { [string]: Vector3 } = {}
				local sizes: { [string]: number } = {}
				for station, asset in assets do
					local moved = TownPropRules.BACK_SPOTS[station]
					expect(moved).to.be.ok()
					local at = TownPropRules.spreadPoint(
						spots[moved.from],
						Vector3.zero,
						moved.turn,
						moved.radius
					)
					-- (CFrame is not in the test runner, so spotFrame's pick is not run here) each stand stands further out
					local before = TownPropRules.FRONT_SPOTS[station]
					expect(
						moved.radius > (if before then before.radius else spots[station].Magnitude)
					).to.equal(true)
					local size, offset = TownPropRules.frontRing(station, asset, true)
					expect(size).to.equal(TownPropRules.BACK_RINGS[station])
					local radius = size :: number
					expect(radius <= TownPropRules.FRONT_RADIUS and radius >= 4).to.equal(true)
					local outward = Vector3.new(at.X, 0, at.Z).Unit
					local middle = at - outward * ((offset :: number) + radius)
					rings[station], sizes[station] = middle, radius
					-- the inner rim stays off the road
					expect(middle.Magnitude - radius >= TownPropRules.ROAD_EDGE - 1e-3).to.equal(
						true
					)
					-- the body's back corners stay on the paving, under the winter lights
					local body = TownPropRules.bodyOf(asset) :: TownPropRules.Body
					local back = body.size.Z / 2 + body.at.Z
					local corner = Vector2.new(at.Magnitude + back, body.size.X / 2).Magnitude
					expect(corner <= TownPropRules.BACK_LIMIT + 1e-3).to.equal(true)
					-- the rim stays outside a spa walk's 10 stud half width
					local bearing = math.atan2(middle.X, middle.Z)
					for k = 0, 5 do
						local off = bearing - k * math.pi / 3
						if math.cos(off) > 0 then
							expect(middle.Magnitude * math.abs(math.sin(off)) - radius >= 10.4).to.equal(
								true
							)
						end
					end
				end
				expect(
					(rings.Advent - rings.EventBooth).Magnitude
						>= sizes.Advent + sizes.EventBooth + 1
				).to.equal(true)
				-- the Pet Stall's ring and its leave edge stay well inside the buy's 20 studs from Spot_Stall
				expect((rings.Stall - spots.Stall).Magnitude + sizes.Stall + 2 <= 18).to.equal(true)
				-- (freePetStand, issue 3600) only the new free pet stand steps back: the group stand keeps its spot and ring
				expect(TownPropRules.stepsBack("Gift", "CleanACat_Prop_FreePetStand")).to.equal(
					true
				)
				-- (freePetSign, issue 4054) and the free pet sign in its place
				expect(TownPropRules.stepsBack("Gift", "CleanACat_Prop_FreePetSign")).to.equal(true)
				expect(TownPropRules.stepsBack("Gift", "CleanACat_Prop_GroupStand")).to.equal(false)
				expect(TownPropRules.stepsBack("Gift", nil)).to.equal(false)
				expect(TownPropRules.stepsBack("Codes", "CleanACat_Prop_CodeStall")).to.equal(true)
				expect(TownPropRules.stepsBack("Board", "CleanACat_Prop_IdeasBoard")).to.equal(
					false
				)
				local size = TownPropRules.frontRing("Gift", "CleanACat_Prop_GroupStand", true)
				expect(size).to.equal(TownPropRules.FRONT_RADIUS)
				-- the new stand's canopy (3.95 studs round, wider than its dais) stays within BACK_LIMIT too
				local gift = TownPropRules.BACK_SPOTS.Gift
				expect(gift.radius + 3.95 <= TownPropRules.BACK_LIMIT).to.equal(true)
				local function withShow(key: string): boolean
					return key == "freePetStand"
				end
				local function without(_key: string): boolean
					return false
				end
				expect(TownPropRules.stationAsset("Gift", withShow)).to.equal(
					"CleanACat_Prop_FreePetStand"
				)
				expect(TownPropRules.stationAsset("Gift", without)).to.equal(
					"CleanACat_Prop_GroupStand"
				)
				expect(TownPropRules.stationAsset("Nowhere", without)).to.equal(nil)
			end
		)
	end)
end
