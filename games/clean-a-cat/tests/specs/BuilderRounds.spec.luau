--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuilderRounds =
		require(Client:WaitForChild("Effects"):WaitForChild("BuilderRounds")) :: any
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)

	describe("BuilderRounds (builderRounds, issue 1739)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuilderRounds.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuilderRounds.FLAG]).to.equal(true)
		end)
		it("works round the box, outside it, on the floor, starting on the near side", function()
			local center = Vector3.new(10, 2, 0)
			local size = Vector3.new(4, 4, 6)
			local from = Vector3.new(10, 0, 20)
			local spots = BuilderRounds.spots(center, size, from)
			expect(#spots).to.equal(BuilderRounds.SPOTS)
			for _, spot in spots do
				expect(spot.Y).to.be.near(0, 1e-6)
				local flat = Vector3.new(spot.X - center.X, 0, spot.Z - center.Z).Magnitude
				expect(flat >= 3).to.equal(true)
			end
			local nearest = spots[1]
			for i = 2, #spots do
				expect((spots[i] - from).Magnitude >= (nearest - from).Magnitude - 1e-6).to.equal(
					true
				)
			end
		end)
		it(
			"never walks across the build on any leg, including the way back to the start",
			function()
				local center = Vector3.new(0, 2, 0)
				for _, size in
					{
						Vector3.new(4, 4, 6),
						Vector3.new(6, 4, 4),
						Vector3.new(5, 4, 5),
						Vector3.new(12, 6, 3),
					}
				do
					local spots = BuilderRounds.spots(center, size, Vector3.new(0, 0, 20))
					for i = 1, #spots do
						local a = spots[i]
						local b = spots[i % #spots + 1]
						for k = 0, 20 do
							local p = a:Lerp(b, k / 20)
							local inside = math.abs(p.X - center.X) < size.X / 2
								and math.abs(p.Z - center.Z) < size.Z / 2
							expect(inside).to.equal(false)
						end
					end
				end
			end
		)
		it("walks, stands, then hammers on each leg", function()
			local walk = BuilderRounds.walkSeconds(5)
			local a, hammering = BuilderRounds.leg(0, walk)
			expect(a).to.equal(0)
			expect(hammering).to.equal(false)
			local done, still = BuilderRounds.leg(walk + 0.01, walk)
			expect(done).to.equal(1)
			expect(still).to.equal(false)
			local _, working = BuilderRounds.leg(walk + BuilderRounds.STAND + 0.01, walk)
			expect(working).to.equal(true)
			expect(BuilderRounds.walkSeconds(0)).to.equal(BuilderRounds.MIN_WALK)
		end)
		it(
			"drops a spot a wall cuts off and keeps the round with the rest (Sync's Garden run)",
			function()
				local front = Vector3.new(0, 0, 4)
				local a = Vector3.new(4, 0, 2)
				local b = Vector3.new(-4, 0, 2)
				local spots = { front, a, front, b }
				local clear = BuilderRounds.clear(spots, {})
				expect(#clear).to.equal(4)
				local noA = BuilderRounds.clear(spots, { false, true, false, false })
				expect(#noA).to.equal(2)
				expect(noA[1]).to.equal(front)
				expect(noA[2]).to.equal(b)
				local noB = BuilderRounds.clear(spots, { false, false, false, true })
				expect(#noB).to.equal(2)
				expect(noB[2]).to.equal(a)
				local alone = BuilderRounds.clear(spots, { false, true, false, true })
				expect(#alone).to.equal(1)
				expect(alone[1]).to.equal(front)
			end
		)
	end)
	describe("build site (buildSite)", function()
		it("changes tool at each spot round the build", function()
			expect(BuilderRounds.task(1)).to.equal("hammer")
			expect(BuilderRounds.task(2)).to.equal("saw")
			expect(BuilderRounds.task(3)).to.equal("paint")
			expect(BuilderRounds.task(4)).to.equal("hammer")
			expect(BuilderRounds.task(0)).to.equal("hammer")
		end)
		it("puts the cones either side of where he works, toward the build", function()
			local work, center = Vector3.new(0, 0, 10), Vector3.new(0, 2, 0)
			local cones, pile, toward = BuilderRounds.flank(work, center)
			expect(#cones).to.equal(2)
			for _, c in cones do
				expect(c.Y).to.equal(0)
				expect(c.Z < work.Z and c.Z > center.Z).to.equal(true) -- a little on toward the build
				expect(math.abs(math.abs(c.X) - BuilderRounds.CONE_SIDE) < 1e-6).to.equal(true)
			end
			expect(cones[1].X * cones[2].X < 0).to.equal(true)
			expect(math.abs(pile.X) > BuilderRounds.CONE_SIDE).to.equal(true)
			expect(toward.Z < -0.99).to.equal(true)
		end)
	end)
	describe("kit (builderKit, issue 3349)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuilderRounds.KIT_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuilderRounds.KIT_FLAG]).to.equal(true)
		end)
		it("puts the toolbox beside his first spot, on his side, away from the build", function()
			local work, center = Vector3.new(0, 0, 10), Vector3.new(0, 2, 0)
			local at = BuilderRounds.kitAt(work, center)
			expect(at.Y).to.equal(0)
			expect(at.Z > work.Z).to.equal(true) -- further from the build than he is
			expect(math.abs(at.X) > 0.5).to.equal(true) -- beside him, not under him
			expect((at - work).Magnitude < 3).to.equal(true)
		end)
		it("hides the board's toolbox whenever the builder is not by the board", function()
			expect(BuilderRounds.kitHidden(true, false, false)).to.equal(false) -- he hammers by the board
			expect(BuilderRounds.kitHidden(true, true, false)).to.equal(true) -- his copy works at the build
			expect(BuilderRounds.kitHidden(true, false, true)).to.equal(true) -- BuilderPuff hides him
			expect(BuilderRounds.kitHidden(false, false, false)).to.equal(true) -- no builder at all
		end)
	end)
	describe("move (builderMove, issue 3725)", function()
		it(
			"works at the station build first, then the room build once the station one is done",
			function()
				expect(BuilderRounds.itemOf({
					station = { item = "SecondTub" },
					room = { item = "HotelRoom3" },
				})).to.equal("SecondTub")
				expect(BuilderRounds.itemOf({ room = { item = "HotelRoom3" } })).to.equal(
					"HotelRoom3"
				)
				expect(BuilderRounds.itemOf({})).to.equal(nil)
			end
		)
	end)
	describe("ground (builderGround, issue 3725)", function()
		it(
			"starts the ground ray just over the spa floor, never at a hanging build's height",
			function()
				expect(BuilderRounds.rayTop(4, 0.5)).to.be.near(0.5 + BuilderRounds.GROUND_UP, 1e-4) -- a jug over a tub
				expect(BuilderRounds.rayTop(-2, 0.5)).to.be.near(-2 + BuilderRounds.GROUND_UP, 1e-4) -- a lower street
				expect(BuilderRounds.rayTop(3, nil)).to.be.near(3 + BuilderRounds.GROUND_UP, 1e-4)
			end
		)
	end)
	describe("one builder (builderOne, issue 4016)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuilderRounds.ONE_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuilderRounds.ONE_FLAG]).to.equal(true)
		end)
		it("hides the real builder whenever a copy of him is about", function()
			expect(BuilderRounds.realHidden(true, false, false)).to.equal(true) -- his copy works at the build
			expect(BuilderRounds.realHidden(false, true, false)).to.equal(true) -- a finish scene holds his copy
			expect(BuilderRounds.realHidden(false, false, true)).to.equal(true) -- his copy walks home
			expect(BuilderRounds.realHidden(true, true, true)).to.equal(true)
		end)
		it("shows the real builder when no copy of him is about", function()
			expect(BuilderRounds.realHidden(false, false, false)).to.equal(false)
		end)
		it("takes the builder back from a scene that lost him or kept him too long", function()
			expect(BuilderRounds.lentOver(true, 0)).to.equal(false)
			expect(BuilderRounds.lentOver(true, BuilderRounds.LENT_MAX - 0.1)).to.equal(false)
			expect(BuilderRounds.lentOver(true, BuilderRounds.LENT_MAX)).to.equal(true)
			expect(BuilderRounds.lentOver(false, 0)).to.equal(true) -- the scene destroyed the copy
		end)
		it("gives a finish scene longer than the longest scene plays", function()
			expect(BuilderRounds.LENT_MAX >= 15).to.equal(true)
		end)
		it("tries a build again that began out of range", function()
			expect(BuilderRounds.far(BuilderRounds.RANGE + 1)).to.equal(true)
			expect(BuilderRounds.far(BuilderRounds.RANGE)).to.equal(false)
			expect(BuilderRounds.far(0)).to.equal(false)
		end)
	end)

	describe("two builders (builderTwo, issue 4050)", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuilderRounds.TWO_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuilderRounds.TWO_FLAG]).to.equal(true)
		end)
		it("shows two builders only with the switch and the pass", function()
			expect(BuilderRounds.builders(true, true)).to.equal(2)
			expect(BuilderRounds.builders(true, false)).to.equal(1)
			expect(BuilderRounds.builders(false, true)).to.equal(1)
			expect(BuilderRounds.builders(false, false)).to.equal(1)
		end)
		it(
			"gives each running build a builder, in slot order, never more than the builders",
			function()
				local tub = { item = "SecondTub", endsAt = 10 }
				local room = { item = "CatHotel", endsAt = 20 }
				local other = { item = "ThirdTub", endsAt = 30 }
				expect(#BuilderRounds.itemsOf({}, 2)).to.equal(0)
				local one = BuilderRounds.itemsOf({ room = room }, 2)
				expect(#one).to.equal(1)
				expect(one[1]).to.equal("CatHotel")
				local two = BuilderRounds.itemsOf({ room = room, station = tub }, 2)
				expect(#two).to.equal(2)
				expect(two[1]).to.equal("SecondTub")
				expect(two[2]).to.equal("CatHotel")
				-- the Second Builder's slot (anyTwoBuilds, issue 4049)
				local pair = BuilderRounds.itemsOf({ station = tub, extra = other }, 2)
				expect(pair[1]).to.equal("SecondTub")
				expect(pair[2]).to.equal("ThirdTub")
				expect(#BuilderRounds.itemsOf({ station = tub, room = room, extra = other }, 2)).to.equal(
					2
				)
				expect(#BuilderRounds.itemsOf({ station = tub, room = room }, 1)).to.equal(1)
			end
		)
		it("keeps the first builder's build first, as one builder picks it", function()
			local builds = { room = { item = "CatHotel" }, extra = { item = "ThirdTub" } }
			expect(BuilderRounds.itemsOf(builds, 2)[1]).to.equal(BuilderRounds.itemOf(builds))
		end)
		it("skips what is not a build", function()
			local items = BuilderRounds.itemsOf(
				{ station = "junk", room = { item = 4 }, other = { item = "X" } },
				2
			)
			expect(#items).to.equal(0)
		end)
		it("knows a build's own site by its name", function()
			expect(BuilderRounds.ownSite("Garden", false, { "Garden" }, { "SecondTub" })).to.equal(
				true
			)
			expect(BuilderRounds.ownSite("BackDoor", false, { "CatHotel", "BackDoor" }, {})).to.equal(
				true
			)
		end)
		it("never takes another running build's site", function()
			-- a tub build while the hotel builds: the back door ends with the hotel, and is the hotel's by name
			expect(
				BuilderRounds.ownSite(
					"BackDoor",
					false,
					{ "SecondTub" },
					{ "CatHotel", "BackDoor" }
				)
			).to.equal(false)
			expect(
				BuilderRounds.ownSite("BackDoor", true, { "SecondTub" }, { "CatHotel", "BackDoor" })
			).to.equal(false)
		end)
		it("takes a site with another name only when it ends with this build", function()
			expect(BuilderRounds.ownSite("SomeSite", true, { "NewBuild" }, { "SecondTub" })).to.equal(
				true
			)
			expect(BuilderRounds.ownSite("SomeSite", false, { "NewBuild" }, { "SecondTub" })).to.equal(
				false
			)
		end)
	end)
end
