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
					if swap then
						expect(table.find(LiveFlags.KEYS, swap.flag)).to.be.ok()
						expect(LiveFlags.OFF_BY_DEFAULT[swap.flag]).to.equal(true)
						expect(swap.asset ~= prop.asset).to.equal(true)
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
				local spots: { [string]: CFrame } = {}
				for index, station in
					{ "Leaderboards", "Stall", "EventBooth", "Codes", "Board", "Gift" }
				do
					local x, z = TownMapRules.ringPoint(TownMapRules.stationAngle(index), 52)
					local at = centre + Vector3.new(x, 0, z)
					spots[TownPropRules.SPOT_PREFIX .. station] = CFrame.lookAt(at, centre)
				end
				spots[TownPropRules.SPOT_PREFIX .. "Advent"] = CFrame.new(1, 2, 3)
				local function find(name: string): CFrame?
					local found: CFrame? = spots[name]
					return found
				end
				-- off: stationLayout's own spot; without stationLayout the town's own Spot_
				local spread = TownPropRules.spotFrame("Advent", find, true) :: CFrame
				expect(math.abs((spread.Position - centre).Magnitude - 36) < 0.01).to.equal(true)
				expect(TownPropRules.spotFrame("Advent", find, false, true)).to.equal(
					CFrame.new(1, 2, 3)
				)
				-- a station that never moved stays on its spot
				expect(TownPropRules.spotFrame("Codes", find, true, true)).to.equal(
					spots[TownPropRules.SPOT_PREFIX .. "Codes"]
				)
				local walkHalf, stripeHalf, paving = 10, 3, 60
				local pairsBeside: { [string]: string } =
					{ Advent = "EventBooth", Feedback = "Stall" }
				for station, neighbour in pairsBeside do
					local prop: TownPropRules.Prop? = nil
					local beside: TownPropRules.Prop? = nil
					for _, each in TownPropRules.PROPS do
						if each.station == station then
							prop = each
						elseif each.station == neighbour then
							beside = each
						end
					end
					local body =
						TownPropRules.bodyOf((prop :: TownPropRules.Prop).asset) :: TownPropRules.Body
					local other =
						TownPropRules.bodyOf((beside :: TownPropRules.Prop).asset) :: TownPropRules.Body
					local frame = TownPropRules.spotFrame(station, find, true, true) :: CFrame
					-- at the spots' height, facing the fountain, on the paving
					expect(math.abs(frame.Position.Y - centre.Y) < 1e-6).to.equal(true)
					local toCentre = Vector3.new(centre.X, frame.Position.Y, centre.Z)
						- frame.Position
					expect(frame.LookVector:Dot(toCentre.Unit) > 0.999).to.equal(true)
					local back = (frame * CFrame.new(0, 0, body.at.Z + body.size.Z / 2)).Position
					expect((back - centre).Magnitude < paving).to.equal(true)
					-- its body is off every spa walk's paw stripe and all but a stud of the walk's width
					local middle = (frame * CFrame.new(body.at.X, 0, body.at.Z)).Position - centre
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
					local next = (spots[TownPropRules.SPOT_PREFIX .. neighbour] * CFrame.new(
						other.at.X,
						0,
						other.at.Z
					)).Position - centre
					local between = Vector3.new(middle.X - next.X, 0, middle.Z - next.Z).Magnitude
					expect(between - body.size.X / 2 - other.size.X / 2 >= 4).to.equal(true)
				end
			end
		)
	end)
end
