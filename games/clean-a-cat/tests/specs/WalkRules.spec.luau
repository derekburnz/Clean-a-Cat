--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WalkRules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WalkRules"))

return function()
	describe("WalkRules", function()
		it("times a walk at the model's speed, or the default", function()
			expect(WalkRules.duration(13, 6.5)).to.equal(2)
			expect(WalkRules.duration(13, nil)).to.equal(13 / WalkRules.DEFAULT_SPEED)
			expect(WalkRules.duration(-1, 6.5)).to.equal(0)
		end)

		it("is not under way before it starts, and stops at the mat", function()
			expect(WalkRules.progress(-0.1, 2)).to.equal(nil)
			expect(WalkRules.progress(1, 2)).to.equal(0.5)
			expect(WalkRules.progress(5, 2)).to.equal(1)
			expect(WalkRules.progress(0, 0)).to.equal(1)
		end)

		it("faces the way of a walk up the line, not of a step back", function()
			local mat, look = Vector3.new(0, 0, 0), Vector3.new(0, 0, 1) -- faces +Z, as the queue mats
			expect(WalkRules.facesTravel(Vector3.new(0, 0, -16), mat, look)).to.equal(true)
			expect(WalkRules.facesTravel(Vector3.new(0, 0, 4), mat, look)).to.equal(false)
			expect(WalkRules.facesTravel(Vector3.new(0, 3, 0), mat, look)).to.equal(false)
		end)
	end)

	describe("WalkRules walkTurn (issue 1507)", function()
		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-9
		end
		it("turns to walk any real walk, whatever way it goes, and shuffles a short one", function()
			local mat = Vector3.new(0, 0, 0)
			expect(WalkRules.turnsToWalk(Vector3.new(4, 0, 0), mat)).to.equal(true) -- across the mat's facing
			expect(WalkRules.turnsToWalk(Vector3.new(0, 0, 4), mat)).to.equal(true) -- a step back
			expect(WalkRules.turnsToWalk(Vector3.new(0.5, 0, 0.5), mat)).to.equal(false)
			expect(WalkRules.turnsToWalk(Vector3.new(0, 9, 0), mat)).to.equal(false) -- height is no walk
		end)
		it("turns in as the walk starts and out as it ends", function()
			local into, out = WalkRules.turns(0, 2)
			expect(into).to.equal(0)
			expect(out).to.equal(0)
			into, out = WalkRules.turns(WalkRules.TURN_SECONDS, 2)
			expect(into).to.equal(1)
			expect(out).to.equal(0)
			into, out = WalkRules.turns(1, 2)
			expect(into).to.equal(1)
			expect(out).to.equal(0)
			into, out = WalkRules.turns(2, 2)
			expect(into).to.equal(1)
			expect(out).to.equal(1)
			-- a walk shorter than two turns splits its time
			into, out = WalkRules.turns(0.1, 0.2)
			expect(into).to.equal(1)
			expect(out).to.equal(0)
		end)
		it("eases the walk in and out, never backwards, and arrives on time", function()
			expect(WalkRules.eased(0, 2)).to.equal(0)
			expect(near(WalkRules.eased(1, 2), 1)).to.equal(true)
			expect(near(WalkRules.eased(0.5, 2), 0.5)).to.equal(true)
			local last = 0
			for i = 1, 100 do
				local at = WalkRules.eased(i / 100, 2)
				expect(at >= last).to.equal(true)
				last = at
			end
			-- slow while the turn runs: a tenth of the way through the first turn, far less than a tenth of its ground
			local f = WalkRules.TURN_SECONDS / 2
			expect(WalkRules.eased(f * 0.1, 2) < 0.02 * f).to.equal(true)
			-- a very short walk is all ease
			expect(near(WalkRules.eased(0.5, 0.1), 0.5)).to.equal(true)
			expect(WalkRules.eased(0.4, 0)).to.equal(0.4)
		end)
	end)

	-- Switch walkAround (issue 1723): a walk bows round the customers standing on its line.
	describe("WalkRules.bow", function()
		local LiveFlags = require(
			game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LiveFlags")
		)
		local FROM = Vector3.new(0, 3, 0)
		local TO = Vector3.new(20, 3, 0)
		local AWAY = Vector3.new(0, 0, 1) -- behind the line
		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-6
		end

		-- The nearest the walk comes to any of `others`, on the flat.
		local function nearest(bow: WalkRules.Bow?, others: { Vector3 }): number
			local least = math.huge
			for i = 0, 400 do
				local at = WalkRules.along(FROM, TO, bow, i / 400)
				for _, other in others do
					local gap = Vector3.new(at.X - other.X, 0, at.Z - other.Z).Magnitude
					least = math.min(least, gap)
				end
			end
			return least
		end

		it("is a switch, off by default", function()
			expect(table.find(LiveFlags.KEYS, WalkRules.AROUND_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WalkRules.AROUND_FLAG]).to.equal(true)
		end)

		it("leaves a clear walk and a shuffle alone", function()
			expect(WalkRules.bow(FROM, TO, {}, AWAY)).to.equal(nil)
			-- beside the line, a body and more away
			expect(WalkRules.bow(FROM, TO, { Vector3.new(10, 3, 2.5) }, AWAY)).to.equal(nil)
			-- past the end, and behind the start
			expect(WalkRules.bow(FROM, TO, { Vector3.new(23, 3, 0), Vector3.new(-3, 3, 0) }, AWAY)).to.equal(
				nil
			)
			-- the neighbour on the next spot along is not someone the walk passes
			expect(WalkRules.bow(FROM, TO, { Vector3.new(20.3, 3, 0) }, AWAY)).to.equal(nil)
			expect(WalkRules.bow(FROM, Vector3.new(1, 3, 0), { Vector3.new(0.5, 3, 0) }, AWAY)).to.equal(
				nil
			)
			-- and with no bow the walk is the straight line
			expect(WalkRules.along(FROM, TO, nil, 0.25)).to.equal(Vector3.new(5, 3, 0))
		end)

		it("goes round one customer on the line, behind them, and ends on the spot", function()
			local others = { Vector3.new(10, 3, 0) }
			local bow = WalkRules.bow(FROM, TO, others, AWAY) :: WalkRules.Bow
			expect(bow).to.be.ok()
			expect(bow.side:Dot(AWAY) > 0.99).to.equal(true)
			expect(near(bow.amount, WalkRules.CLEAR)).to.equal(true)
			expect(WalkRules.along(FROM, TO, bow, 0)).to.equal(FROM)
			expect(WalkRules.along(FROM, TO, bow, 1)).to.equal(TO)
			expect(near(WalkRules.along(FROM, TO, bow, 0.5).Z, WalkRules.CLEAR)).to.equal(true)
			expect(nearest(bow, others) >= WalkRules.CLEAR - 0.01).to.equal(true)
			expect(nearest(nil, others) < 0.1).to.equal(true)
			-- the height is the line's own
			expect(WalkRules.along(FROM, TO, bow, 0.5).Y).to.equal(3)
		end)

		it("stays out past a row of customers and comes back in after the last", function()
			local others =
				{ Vector3.new(6, 3, 0.3), Vector3.new(10, 3, -0.2), Vector3.new(14, 3, 0) }
			local bow = WalkRules.bow(FROM, TO, others, AWAY) :: WalkRules.Bow
			expect(near(bow.first, (6 - WalkRules.BOW_LEAD) / 20)).to.equal(true)
			expect(near(bow.last, (14 + WalkRules.BOW_LEAD) / 20)).to.equal(true)
			expect(near(bow.amount, WalkRules.CLEAR + 0.3)).to.equal(true)
			for i = 6, 14 do
				expect(near(WalkRules.bowAt(bow, i / 20), bow.amount)).to.equal(true)
			end
			expect(WalkRules.bowAt(bow, 0)).to.equal(0)
			expect(WalkRules.bowAt(bow, 1)).to.equal(0)
			expect(nearest(bow, others) >= WalkRules.CLEAR - 0.01).to.equal(true)
			-- one smooth path: no step along it is a jump
			local last = WalkRules.along(FROM, TO, bow, 0)
			for i = 1, 200 do
				local at = WalkRules.along(FROM, TO, bow, i / 200)
				expect((at - last).Magnitude < 0.25).to.equal(true)
				last = at
			end
		end)

		it(
			"never bows more than BOW_MAX, and never toward the counter when a way is given",
			function()
				local others = { Vector3.new(10, 3, 2) } -- standing on the bow's own side
				local bow = WalkRules.bow(FROM, TO, others, AWAY) :: WalkRules.Bow
				expect(bow.side:Dot(AWAY) > 0.99).to.equal(true)
				expect(bow.amount <= WalkRules.BOW_MAX).to.equal(true)
				expect(near(bow.amount, WalkRules.CLEAR + 2)).to.equal(true)
				local toward = WalkRules.bow(FROM, TO, others, -AWAY) :: WalkRules.Bow
				expect(toward.side:Dot(AWAY) < -0.99).to.equal(true)
				expect(near(toward.amount, WalkRules.CLEAR - 2)).to.equal(true)
			end
		)

		it(
			"picks the side that needs less when the walk goes straight along the way given",
			function()
				-- walking straight away from the counter: the customer on the line stands a little to the walker's right
				local right = Vector3.new(-(TO - FROM).Unit.Z, 0, (TO - FROM).Unit.X)
				local other = Vector3.new(10, 3, 0) + right * 0.5
				local bow = WalkRules.bow(FROM, TO, { other }, (TO - FROM).Unit) :: WalkRules.Bow
				expect(bow.side:Dot(right) < -0.99).to.equal(true)
				expect(near(bow.amount, WalkRules.CLEAR - 0.5)).to.equal(true)
				local none = WalkRules.bow(FROM, TO, { other }, nil) :: WalkRules.Bow
				expect(none.side:Dot(right) < -0.99).to.equal(true)
			end
		)

		it("starts the bow at the walk's start when the first customer is close", function()
			local bow = WalkRules.bow(FROM, TO, { Vector3.new(1, 3, 0) }, AWAY) :: WalkRules.Bow
			expect(bow.out).to.equal(0)
			expect(WalkRules.along(FROM, TO, bow, 0)).to.equal(FROM)
			expect(near(WalkRules.bowAt(bow, bow.first), bow.amount)).to.equal(true)
			expect(bow.first > 0).to.equal(true)
			expect(WalkRules.bowAt(bow, bow.first / 2) < bow.amount).to.equal(true)
			-- and the same at the far end
			local late = WalkRules.bow(FROM, TO, { Vector3.new(19, 3, 0) }, AWAY) :: WalkRules.Bow
			expect(late.back).to.equal(1)
			expect(late.last < 1).to.equal(true)
			expect(WalkRules.along(FROM, TO, late, 1)).to.equal(TO)
		end)
	end)

	describe("WalkRules.wayOut", function()
		local AT = Vector3.new(0, 3, 0)
		local SIDE = Vector3.new(1, 0, 0)
		local BACK = Vector3.new(0, 0, 1)

		it("keeps the side way out while it is clear", function()
			expect(WalkRules.wayOut(AT, SIDE, BACK, {})).to.equal(SIDE)
			-- the neighbour on the other side, one behind, and one far along
			local clear = {
				Vector3.new(-3, 3, 0),
				Vector3.new(2, 3, 4),
				Vector3.new(WalkRules.OUT_REACH + 1, 3, 0),
			}
			expect(WalkRules.wayOut(AT, SIDE, BACK, clear)).to.equal(SIDE)
		end)

		it("goes straight back when someone stands on the side way", function()
			expect(WalkRules.wayOut(AT, SIDE, BACK, { Vector3.new(3, 3, 0) })).to.equal(BACK)
			expect(WalkRules.wayOut(AT, SIDE, BACK, { Vector3.new(6, 9, 1.5) })).to.equal(BACK)
		end)
	end)

	describe("WalkRules spaInside (issue 1890)", function()
		-- the walk-in room's doorway in plot 1: the front wall runs across x at z -27, the door facing in (+Z)
		local DOOR = Vector3.new(-10, 0.5, -27)
		local THROUGH = Vector3.new(0, 0, 1)
		local STREET = Vector3.new(-10, 0.5, -40) -- the pavement, outside
		local PLACE = Vector3.new(-1.6, 0.5, -13.4) -- a counter place, inside

		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-4
		end

		it("sends a walk through the door when the wall is between its ends", function()
			expect(WalkRules.doorVia(STREET, PLACE, DOOR, THROUGH)).to.equal(DOOR)
			expect(WalkRules.doorVia(PLACE, STREET, DOOR, THROUGH)).to.equal(DOOR)
		end)

		it("leaves a walk that stays one side of the wall straight", function()
			local lobby = Vector3.new(-22, 0.5, -19.5)
			expect(WalkRules.doorVia(lobby, PLACE, DOOR, THROUGH)).to.equal(nil)
			expect(WalkRules.doorVia(STREET, Vector3.new(0, 0.5, -37), DOOR, THROUGH)).to.equal(nil)
			-- an end in the doorway itself, and a door with no facing
			expect(WalkRules.doorVia(DOOR, PLACE, DOOR, THROUGH)).to.equal(nil)
			expect(WalkRules.doorVia(STREET, PLACE, DOOR, Vector3.zero)).to.equal(nil)
		end)

		it("measures the whole path, both legs, on the flat", function()
			local from = Vector3.new(0, 0.5, -30)
			local via = Vector3.new(0, 9, -27) -- height is not walked
			local to = Vector3.new(4, 0.5, -27)
			expect(near(WalkRules.viaDistance(from, via, to), 7)).to.equal(true)
		end)

		it("walks the legs in order, at one pace", function()
			local from = Vector3.new(0, 0.5, -33) -- 6 studs to the door
			local via = Vector3.new(0, 0.5, -27)
			local to = Vector3.new(2, 0.5, -27) -- 2 studs on: 8 in all
			local function at(share: number): Vector3
				local a, b, leg = WalkRules.viaLeg(from, via, to, share)
				return a:Lerp(b, leg)
			end
			expect(at(0)).to.equal(from)
			expect(at(1)).to.equal(to)
			expect(near(at(0.75).Z, -27)).to.equal(true) -- 6 of 8: the doorway
			expect(near(at(0.375).Z, -30)).to.equal(true) -- half the first leg
			expect(near(at(0.875).X, 1)).to.equal(true) -- half the second
		end)

		it("walks straight when the two ends are the doorway itself", function()
			local spot = Vector3.new(1, 0.5, -27)
			local a, b, leg = WalkRules.viaLeg(spot, spot, spot, 0.5)
			expect(a).to.equal(spot)
			expect(b).to.equal(spot)
			expect(leg).to.equal(1)
		end)
	end)
	describe("WalkRules.route (townRing, issue 2127)", function()
		local function near(a: number, b: number): boolean
			return math.abs(a - b) < 1e-6
		end

		it(
			"goes through the path's end, the pavement and the doorway in that order, leaving out what is nil",
			function()
				local from, to = Vector3.new(0, 0, 0), Vector3.new(0, 0, 40)
				local points = WalkRules.route(from, Vector3.new(10, 0, 0), nil, nil, to)
				expect(#points).to.equal(3)
				expect(points[2]).to.equal(Vector3.new(10, 0, 0))
				expect(#WalkRules.route(from, nil, nil, nil, to)).to.equal(2)
				expect(#WalkRules.route(from, Vector3.one, Vector3.one, Vector3.one, to)).to.equal(
					5
				)
			end
		)

		it("(doorWalk) steps square through the doorway, in and out", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(LiveFlags.OFF_BY_DEFAULT[WalkRules.DOOR_FLAG]).to.equal(true)
			local door, into = Vector3.new(-5, 0.5, -17), Vector3.new(0, 0, 1)
			local kerb, mat = Vector3.new(20, 0.5, -19), Vector3.new(19, 0.5, -3.4)
			local points = WalkRules.route(kerb, nil, nil, door, mat, into)
			expect(#points).to.equal(5)
			expect(points[2]).to.equal(door - into * WalkRules.DOOR_STEP)
			expect(points[3]).to.equal(door)
			expect(points[4]).to.equal(door + into * WalkRules.DOOR_STEP)
			local out = WalkRules.route(mat, nil, nil, door, kerb, into)
			expect(out[2]).to.equal(door + into * WalkRules.DOOR_STEP)
			expect(out[4]).to.equal(door - into * WalkRules.DOOR_STEP)
			-- without the way in, the doorway alone as before
			expect(#WalkRules.route(kerb, nil, nil, door, mat)).to.equal(3)
		end)

		it("(firstSooner) starts on the pavement only until a spa has served somebody", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(LiveFlags.OFF_BY_DEFAULT[WalkRules.NEAR_FLAG]).to.equal(true)
			expect(WalkRules.startsNear(nil)).to.equal(false)
			expect(WalkRules.startsNear(0)).to.equal(true)
			expect(WalkRules.startsNear(1)).to.equal(false)
		end)

		it("walks every leg at one pace", function()
			local points = { Vector3.new(0, 0, 0), Vector3.new(10, 0, 0), Vector3.new(10, 0, 30) }
			expect(near(WalkRules.routeDistance(points), 40)).to.equal(true)
			expect(WalkRules.routeAt(points, 0)).to.equal(points[1])
			expect(WalkRules.routeAt(points, 1)).to.equal(points[3])
			expect(near(WalkRules.routeAt(points, 0.25).X, 10)).to.equal(true)
			expect(near(WalkRules.routeAt(points, 0.125).X, 5)).to.equal(true)
			expect(near(WalkRules.routeAt(points, 0.625).Z, 15)).to.equal(true)
		end)

		it("matches the doorway walk for one point between", function()
			local from, via, to =
				Vector3.new(1, 0.5, -35), Vector3.new(1, 0.5, -27), Vector3.new(5, 0.5, -27)
			for _, share in { 0, 0.3, 0.75, 0.9, 1 } do
				local a, b, leg = WalkRules.viaLeg(from, via, to, share)
				local old = a:Lerp(b, leg)
				expect((WalkRules.routeAt({ from, via, to }, share) - old).Magnitude < 1e-6).to.equal(
					true
				)
			end
		end)
	end)
end
