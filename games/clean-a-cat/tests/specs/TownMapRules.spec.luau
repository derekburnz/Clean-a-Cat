--!strict
return function()
	local TownMapRules = require(game:GetService("ReplicatedStorage").Shared.TownMapRules)
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("TownMapRules (townMap, issue 2047)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, TownMapRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[TownMapRules.FLAG]).to.equal(true)
		end)

		it("takes only a station, Home or a spa that exists", function()
			for _, station in TownMapRules.STATIONS do
				expect(TownMapRules.spot(station, 6)).to.equal(station)
			end
			expect(TownMapRules.spot("Home", 6)).to.equal("Home")
			expect(TownMapRules.spot("Spa1", 6)).to.equal("Spa1")
			expect(TownMapRules.spot("Spa6", 6)).to.equal("Spa6")
			expect(TownMapRules.spot("Spa7", 6)).to.equal(nil)
			expect(TownMapRules.spot("Spa0", 6)).to.equal(nil)
			expect(TownMapRules.spot("Spa12", 6)).to.equal(nil)
			expect(TownMapRules.spot("Vault", 6)).to.equal(nil)
			expect(TownMapRules.spot(5, 6)).to.equal(nil)
			expect(TownMapRules.spot(nil, 6)).to.equal(nil)
			expect(TownMapRules.spot(string.rep("a", 40), 6)).to.equal(nil)
		end)

		it("sends Home to the player's own spa and SpaN to spa N", function()
			expect(TownMapRules.slotOf("Home", 3)).to.equal(3)
			expect(TownMapRules.slotOf("Home", nil)).to.equal(nil)
			expect(TownMapRules.slotOf("Spa4", 3)).to.equal(4)
			expect(TownMapRules.slotOf("Stall", 3)).to.equal(nil)
		end)

		it("refuses a trip while carrying, off, off the ring or within 2 s of the last", function()
			expect(TownMapRules.allowed(true, true, false, nil, 10)).to.equal(true)
			expect(TownMapRules.allowed(true, true, true, nil, 10)).to.equal(false)
			expect(TownMapRules.allowed(false, true, false, nil, 10)).to.equal(false)
			expect(TownMapRules.allowed(true, false, false, nil, 10)).to.equal(false)
			expect(TownMapRules.allowed(true, true, false, 9, 10)).to.equal(false)
			expect(TownMapRules.allowed(true, true, false, 8, 10)).to.equal(true)
		end)
		it(
			"holds a trip back only for a cat in the arms, not one at the counter (homeDoorCat, issue 3885)",
			function()
				expect(TownMapRules.carried("door", true)).to.equal(false)
				expect(TownMapRules.carried("arms", true)).to.equal(true)
				expect(TownMapRules.carried(nil, true)).to.equal(false)
				-- off: any carry state, as before
				expect(TownMapRules.carried("door", false)).to.equal(true)
				expect(TownMapRules.carried("arms", false)).to.equal(true)
				expect(TownMapRules.carried(nil, false)).to.equal(false)
			end
		)
		it("fades 0.4 s in all and lifts once the character moved or the hold ran out", function()
			expect(TownMapRules.FADE_SECONDS * 2).to.equal(0.4)
			expect(TownMapRules.fadeMayLift(0, 0.3)).to.equal(false)
			expect(TownMapRules.fadeMayLift(TownMapRules.MOVED_STUDS, 0.1)).to.equal(true)
			expect(TownMapRules.fadeMayLift(0, TownMapRules.HOLD_MAX)).to.equal(true)
		end)
		it("puts the fountain in the map's middle and spa 1 below it, spa 2 to the west", function()
			local u, v = TownMapRules.mapPoint(0, 0)
			expect(u).to.equal(0.5)
			expect(v).to.equal(0.5)
			local x1, z1 = TownMapRules.ringPoint(TownMapRules.spaAngle(1), 150)
			local u1, v1 = TownMapRules.mapPoint(x1, z1)
			expect(math.abs(u1 - 0.5) < 1e-6).to.equal(true)
			expect(math.abs(v1 - 0.875) < 1e-6).to.equal(true)
			local x2 = TownMapRules.ringPoint(TownMapRules.spaAngle(2), 150)
			expect(x2 < 0).to.equal(true)
			-- every spa and station lands on the picture
			for slot = 1, 6 do
				local x, z = TownMapRules.ringPoint(TownMapRules.spaAngle(slot), 150)
				local u, v = TownMapRules.mapPoint(x, z)
				expect(u > 0 and u < 1 and v > 0 and v < 1).to.equal(true)
			end
			local xs = TownMapRules.ringPoint(TownMapRules.stationAngle(2), TownMapRules.PIN_RADIUS)
			expect(math.abs(xs + TownMapRules.PIN_RADIUS) < 1e-6).to.equal(true) -- the stall is due west
			-- the mailbox's pin stands inside the ring on the Stall's bearing; every pin lands on the card
			local feedback = table.find(TownMapRules.STATIONS, "Feedback") :: number
			for index = 1, #TownMapRules.STATIONS do
				local px, pz = TownMapRules.pinPoint(index)
				local pu, pv = TownMapRules.mapPoint(px, pz)
				expect(pu > 0 and pu < 1 and pv > 0 and pv < 1).to.equal(true)
			end
			local fx, fz = TownMapRules.pinPoint(feedback)
			local sx, sz = TownMapRules.pinPoint(2)
			expect(fx < 0 and fx > sx).to.equal(true)
			expect(math.abs(fz - sz * (fx / sx)) < 1e-6).to.equal(true)
			-- far enough from the Stall's pin that the two never hide each other on a small phone (issue 3459)
			expect(math.sqrt((fx - sx) ^ 2 + (fz - sz) ^ 2) >= 75).to.equal(true)
			-- (ringFront, issue 3527) beside the Ideas Board the mailbox's pin is the inner one on the Board's bearing
			local board = table.find(TownMapRules.STATIONS, "Board") :: number
			local gx, gz = TownMapRules.pinPoint(feedback, true, true)
			local bx, bz = TownMapRules.pinPoint(board, true, true)
			expect(math.abs(gz - bz * (gx / bx)) < 1e-6 and gx * bx > 0).to.equal(true)
			expect(math.sqrt((gx - bx) ^ 2 + (gz - bz) ^ 2) >= 75).to.equal(true)
			-- the card shows the picture's middle, centred
			local offset, size = TownMapRules.viewRect()
			expect(math.abs(offset * 2 + size - TownMapRules.MAP_PIXELS) < 1e-6).to.equal(true)
		end)

		it(
			"shows a station's pin only while its stand stands, the group stand in the sixth gap",
			function()
				local function none(_key: string): boolean
					return false
				end
				local function all(key: string): boolean
					return key ~= "bellsGone" -- (issue 4744) the one switch that takes a stand away
				end
				for _, station in TownMapRules.STATIONS do
					expect(TownMapRules.shown(station, all)).to.equal(true)
					expect(TownMapRules.shown(station, none)).to.equal(false)
				end
				expect(TownMapRules.shown("Advent", all)).to.equal(false) -- off the map
				expect(TownMapRules.shown("Vault", all)).to.equal(false)
				local gift = table.find(TownMapRules.STATIONS, "Gift") :: number
				local gx, gz = TownMapRules.pinPoint(gift)
				local ex, ez =
					TownMapRules.ringPoint(TownMapRules.stationAngle(6), TownMapRules.PIN_RADIUS)
				expect(math.abs(gx - ex) < 1e-6 and math.abs(gz - ez) < 1e-6).to.equal(true)
				-- south east of the fountain: east (+X) and south (+Z)
				expect(gx > 0 and gz > 0).to.equal(true)
				expect(TownMapRules.picture(false)).to.equal("TownMap")
				expect(TownMapRules.picture(true)).to.equal("TownMapWinter")
			end
		)

		it("counts a player home inside their plot's box and a little round it", function()
			local size = Vector3.new(70, 20, 70)
			expect(TownMapRules.away(Vector3.new(0, 0, 0), size)).to.equal(false)
			expect(TownMapRules.away(Vector3.new(38, 50, 0), size)).to.equal(false)
			expect(TownMapRules.away(Vector3.new(0, 0, -45), size)).to.equal(true)
		end)

		it(
			"shows the Spa pill only far from the spa and keeps it until back near (homeFar, issue 3767)",
			function()
				local size = Vector3.new(70, 20, 70)
				expect(TownMapRules.FAR_FLAG).to.equal("homeFar")
				expect(TownMapRules.NEAR < TownMapRules.FAR).to.equal(true)
				-- inside the box, and height not counted
				expect(TownMapRules.homeGap(Vector3.new(10, 90, -20), size)).to.equal(0)
				-- straight out the front, and out past a corner along the floor
				expect(TownMapRules.homeGap(Vector3.new(0, 0, -60), size)).to.equal(25)
				expect(TownMapRules.homeGap(Vector3.new(38, 0, 39), size)).to.equal(5)
				-- the spa's own front step (about 10 out) never shows it
				expect(TownMapRules.farFromHome(10, false)).to.equal(false)
				expect(TownMapRules.farFromHome(TownMapRules.FAR, false)).to.equal(false)
				expect(TownMapRules.farFromHome(TownMapRules.FAR + 1, false)).to.equal(true)
				-- between NEAR and FAR it keeps what it was
				local middle = (TownMapRules.NEAR + TownMapRules.FAR) / 2
				expect(TownMapRules.farFromHome(middle, true)).to.equal(true)
				expect(TownMapRules.farFromHome(middle, false)).to.equal(false)
				expect(TownMapRules.farFromHome(TownMapRules.NEAR, true)).to.equal(false)
			end
		)

		it("reads Teleport Spa and steps away behind a menu (teleportSpa, issue 4005)", function()
			expect(TownMapRules.TELEPORT_FLAG).to.equal("teleportSpa")
			expect(TownMapRules.homeWord(true)).to.equal("Teleport Spa")
			expect(TownMapRules.homeWord(false)).to.equal("Spa")
			-- shown, carrying, covered, teleport, gone
			expect(TownMapRules.homeShows(true, false, false, true, false)).to.equal(true)
			expect(TownMapRules.homeShows(true, false, true, true, false)).to.equal(false)
			expect(TownMapRules.homeShows(true, true, false, true, false)).to.equal(false)
			expect(TownMapRules.homeShows(false, false, false, true, false)).to.equal(false)
			-- the switch off: only what the controller asked, as before
			expect(TownMapRules.homeShows(true, false, true, false, false)).to.equal(true)
		end)

		it("never shows the Home button once it is taken away (homeGone, issue 4763)", function()
			expect(TownMapRules.GONE_FLAG).to.equal("homeGone")
			for _, teleport in { true, false } do -- the pill, and what stood there before it
				expect(TownMapRules.homeShows(true, false, false, teleport, false)).to.equal(true)
				expect(TownMapRules.homeShows(true, false, false, teleport, true)).to.equal(false)
			end
			-- the map's own trip home is still a trip
			expect(TownMapRules.spot("Home", 6)).to.equal("Home")
		end)

		it("knows when a card stands on the Home button (spaClearCard, issue 4110)", function()
			expect(TownMapRules.CARD_FLAG).to.equal("spaClearCard")
			-- the pill at the bottom middle of a 750 by 390 phone, as the Studio check measured it
			local low, high = Vector2.new(290, 318), Vector2.new(459, 366)
			-- Suds's card across the bottom middle
			expect(TownMapRules.cardOver(low, high, Vector2.new(168, 250), Vector2.new(647, 378))).to.equal(
				true
			)
			-- a card that ends just above the pill is still too close, one well above is not
			expect(TownMapRules.cardOver(low, high, Vector2.new(168, 200), Vector2.new(647, 314))).to.equal(
				true
			)
			expect(TownMapRules.cardOver(low, high, Vector2.new(168, 150), Vector2.new(647, 300))).to.equal(
				false
			)
			-- the small card at the top right, and one wholly to the side
			expect(TownMapRules.cardOver(low, high, Vector2.new(400, 60), Vector2.new(740, 160))).to.equal(
				false
			)
			expect(TownMapRules.cardOver(low, high, Vector2.new(480, 250), Vector2.new(740, 378))).to.equal(
				false
			)
		end)
	end)
end
