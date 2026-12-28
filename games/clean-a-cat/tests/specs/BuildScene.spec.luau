--!strict
return function()
	local Client =
		game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"):WaitForChild("Client")
	local BuildScene = require(Client:WaitForChild("Effects"):WaitForChild("BuildScene")) :: any

	describe("the build scene", function()
		it("is short and can be skipped before the pieces fall", function()
			expect(BuildScene.total() <= 5.5).to.equal(true)
			expect(BuildScene.SKIP_AFTER < BuildScene.IN + BuildScene.HOLD_GHOST).to.equal(true)
		end)
		it("starts at the player's view with nothing working", function()
			local beat = BuildScene.at(0)
			expect(beat.camIn).to.equal(0)
			expect(beat.working).to.equal(false)
			expect(beat.finishing).to.equal(false)
			expect(beat.done).to.equal(false)
		end)
		it("works with the camera in, then finishes, then gives the camera back", function()
			local mid = BuildScene.at(BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.WORK / 2)
			expect(mid.camIn).to.equal(1)
			expect(mid.working).to.equal(true)
			expect(mid.camOut).to.equal(0)
			local last = BuildScene.at(BuildScene.total())
			expect(last.done).to.equal(true)
			expect(last.camOut).to.equal(1)
			expect(last.finishing).to.equal(true)
		end)
		it("drops every piece, bottom first, and lands the last before the work ends", function()
			local n = 12
			local workEnd = BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.WORK
			for i = 1, n do
				local p = BuildScene.pieceFall(BuildScene.IN, i, n)
				expect(p).to.equal(0)
				local landed = BuildScene.pieceFall(workEnd - BuildScene.SETTLE + 0.01, i, n)
				expect(landed).to.equal(1)
			end
			local mid = BuildScene.IN + BuildScene.HOLD_GHOST + 0.5
			local first = BuildScene.pieceFall(mid, 1, n)
			local last = BuildScene.pieceFall(mid, n, n)
			expect(first >= last).to.equal(true)
		end)
		it("bounces a landed piece a little and then lets it rest", function()
			local from = BuildScene.IN + BuildScene.HOLD_GHOST
			local _, up = BuildScene.pieceFall(from + BuildScene.FALL + BuildScene.BOUNCE / 2, 1, 1)
			expect(up > 0 and up <= BuildScene.BOUNCE_UP).to.equal(true)
			local _, rest =
				BuildScene.pieceFall(from + BuildScene.FALL + BuildScene.BOUNCE + 0.05, 1, 1)
			expect(rest).to.equal(0)
		end)
		it("fades the ghost as the pieces land", function()
			expect(BuildScene.ghostFade(0, 10)).to.equal(BuildScene.GHOST_SEE)
			expect(BuildScene.ghostFade(10, 10)).to.equal(1)
			expect(BuildScene.ghostFade(5, 10) > BuildScene.GHOST_SEE).to.equal(true)
			expect(BuildScene.ghostFade(0, 0)).to.equal(1)
		end)
		it("brings pieces in layer by layer, each along the build (dropClean)", function()
			local low = Vector3.new(5, 1, 0)
			local high = Vector3.new(0, 3, 0)
			expect(BuildScene.comesBefore(low, high, true)).to.equal(true)
			expect(BuildScene.comesBefore(high, low, true)).to.equal(false)
			-- one layer: from one end to the other, whatever the small height difference
			local near = Vector3.new(1, 1.84, -11)
			local far = Vector3.new(9, 1.83, -12)
			expect(BuildScene.comesBefore(near, far, true)).to.equal(true)
			expect(BuildScene.comesBefore(far, near, true)).to.equal(false)
			expect(BuildScene.comesBefore(far, near, false)).to.equal(true) -- along Z
			expect(BuildScene.comesBefore(near, near, true)).to.equal(false)
		end)
		it("brings pieces in from the side when there is no room above (dropClean)", function()
			local toward = Vector3.new(0, 0, 1)
			local plain = BuildScene.comesFrom(12, toward)
			expect(plain.Y).to.equal(12)
			expect(plain.Z).to.equal(0)
			local under = BuildScene.comesFrom(0, toward)
			expect(under.Y).to.equal(0)
			expect(math.abs(under.Z - BuildScene.DROP_MIN) < 1e-6).to.equal(true)
			local low = BuildScene.comesFrom(1, toward)
			expect(low.Y).to.equal(1)
			expect(math.abs(low.Z - (BuildScene.DROP_MIN - 1)) < 1e-6).to.equal(true)
			expect(BuildScene.comesFrom(BuildScene.DROP_LOW, toward).Z).to.equal(0)
			expect(BuildScene.comesFrom(0, Vector3.zero).Magnitude).to.equal(0)
		end)
		it("lights the landed pieces step by step, then fades (finishShow)", function()
			local fill0, outline0 = BuildScene.litAt(0, 8, 0)
			expect(fill0).to.equal(1)
			expect(outline0).to.equal(1)
			local was = 1
			for landed = 1, 8 do
				local fill = BuildScene.litAt(landed, 8, 0)
				expect(fill < was).to.equal(true) -- it only grows: never a blink
				was = fill
			end
			local fill, outline = BuildScene.litAt(8, 8, 0)
			expect(math.abs(fill - BuildScene.LIT_FILL) < 1e-6).to.equal(true)
			expect(math.abs(outline - BuildScene.LIT_OUTLINE) < 1e-6).to.equal(true)
			local fillOut, outlineOut = BuildScene.litAt(8, 8, 1)
			expect(fillOut).to.equal(1)
			expect(outlineOut).to.equal(1)
			expect(BuildScene.litAt(3, 0, 0)).to.equal(1)
		end)
	end)

	describe("the ghosts", function()
		it("makes the new ready builds and takes away the gone ones", function()
			local add, drop = BuildScene.diff(
				{ SecondTub = true, Counter1 = true },
				{ Counter1 = true, Rinser1 = true }
			)
			expect(#add).to.equal(1)
			expect(add[1]).to.equal("Rinser1")
			expect(#drop).to.equal(1)
			expect(drop[1]).to.equal("SecondTub")
		end)
	end)

	describe("the Spa Level scene", function()
		it(
			"lifts the old front, drops the new one, then sparkles and gives the camera back",
			function()
				local lifting = BuildScene.levelAt(BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT / 2)
				expect(lifting.lift > 0 and lifting.lift < 1).to.equal(true)
				expect(lifting.dropping).to.equal(false)
				local dropping =
					BuildScene.levelAt(BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT + 0.5)
				expect(dropping.dropping).to.equal(true)
				expect(dropping.sparkles).to.equal(0)
				local done = BuildScene.levelAt(BuildScene.levelTotal())
				expect(done.done).to.equal(true)
				expect(done.camOut).to.equal(1)
				expect(done.sparkles).to.equal(BuildScene.LEVEL_SPARKLES)
				expect(done.roof).to.equal(true)
			end
		)
		it("lands every group before the drop ends", function()
			local dropEnd = BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT + BuildScene.LEVEL_DROP
			for i = 1, BuildScene.LEVEL_GROUPS do
				expect(BuildScene.levelFall(dropEnd, i, BuildScene.LEVEL_GROUPS)).to.equal(1)
				expect(BuildScene.levelFall(BuildScene.LEVEL_IN, i, BuildScene.LEVEL_GROUPS)).to.equal(
					0
				)
			end
		end)
		it("frames a wide front further out on a tall phone than on a wide screen", function()
			local wide = BuildScene.levelFrame(50, 22, 70, 16 / 9)
			local tall = BuildScene.levelFrame(50, 22, 70, 0.56)
			expect(tall > wide).to.equal(true)
			expect(wide >= 25).to.equal(true)
		end)
		it("picks the pieces a level gains and the front it replaces", function()
			local gained, lost = BuildScene.levelPieces({
				"Plot_Show_Tier2_Outside_Decor",
				"Plot_Show_Tier3_Outside_Decor",
				"Plot_Show_TierOnly2_Front",
				"Plot_Show_TierOnly3_Front",
				"Plot_Walls",
			}, 3)
			table.sort(gained)
			expect(#gained).to.equal(2)
			expect(gained[1]).to.equal("Plot_Show_Tier3_Outside_Decor")
			expect(gained[2]).to.equal("Plot_Show_TierOnly3_Front")
			expect(#lost).to.equal(1)
			expect(lost[1]).to.equal("Plot_Show_TierOnly2_Front")
		end)
		it("boxes a build's pieces round their world corners (builderKit, issue 3349)", function()
			local none = BuildScene.boxAround({})
			expect(none).to.equal(nil)
			local c, size = BuildScene.boxAround({
				Vector3.new(-1, 0, -1),
				Vector3.new(1, 2, 1),
				Vector3.new(7, 2, 0.5),
			})
			expect((c :: Vector3).Y).to.be.near(1, 1e-4)
			expect((size :: Vector3).X).to.be.near(8, 1e-4) -- -1 to 7
			expect((size :: Vector3).Z).to.be.near(2, 1e-4)
		end)
	end)
	describe("the builder's walk and the clear shot (issue 3725)", function()
		local workFrom = BuildScene.IN + BuildScene.HOLD_GHOST
		local workTo = workFrom + BuildScene.WORK
		it("never moves him faster than a walk between spots", function()
			local stops = {
				Vector3.new(0, 0, 6),
				Vector3.new(6, 0, 3),
				Vector3.new(0, 0, 6),
				Vector3.new(-6, 0, 3),
			}
			local legs = BuildScene.route(Vector3.new(2, 0, 9), stops, workFrom, workTo)
			expect(#legs >= 2).to.equal(true)
			for _, leg in legs do
				local d = (leg.to - leg.from).Magnitude
				if d > 0.05 then
					expect(d / leg.walk <= BuildScene.SPEED + 1e-3).to.equal(true)
				end
			end
			local last = legs[#legs]
			expect(last.at + last.walk <= workTo + 1e-3).to.equal(true)
		end)
		it("drops spots so each gets time to work, keeping the first", function()
			local far = {
				Vector3.new(0, 0, 0),
				Vector3.new(20, 0, 0),
				Vector3.new(0, 0, 0),
				Vector3.new(-20, 0, 0),
			}
			local legs = BuildScene.route(nil, far, workFrom, workTo)
			expect(#legs).to.equal(1) -- only the walk in (no walk): the first spot alone
			expect(legs[1].walk).to.equal(0)
			local pos, walking = BuildScene.routeAt(legs, 2)
			expect(pos.X).to.be.near(0, 1e-4)
			expect(walking).to.equal(false)
		end)
		it("starts a far off builder no further than he can walk in before the work", function()
			local legs =
				BuildScene.route(Vector3.new(0, 0, 100), { Vector3.zero }, workFrom, workTo)
			expect(legs[1].walk <= BuildScene.WALK_IN_MAX + 1e-3).to.equal(true)
			expect(legs[1].from.Magnitude <= BuildScene.SPEED * BuildScene.WALK_IN_MAX + 1e-3).to.equal(
				true
			)
		end)
		it("walks facing the way he goes, then stands still to work", function()
			local legs = BuildScene.route(Vector3.new(0, 0, 4), { Vector3.zero }, workFrom, workTo)
			local mid, walking, heading = BuildScene.routeAt(legs, legs[1].walk / 2)
			expect(walking).to.equal(true)
			expect(heading.Z < 0).to.equal(true)
			expect(mid.Z > 0 and mid.Z < 4).to.equal(true)
			local done, still = BuildScene.routeAt(legs, workFrom + 0.5)
			expect(still).to.equal(false)
			expect(done.Z).to.be.near(0, 1e-4)
		end)
		it("takes the first clear shot, else the clearest pulled in", function()
			local i, share = BuildScene.pickView({ 0.3, 1.05, 2 })
			expect(i).to.equal(2)
			expect(share).to.equal(1)
			local j, part = BuildScene.pickView({ 0.3, 0.7, 0.5 })
			expect(j).to.equal(2)
			expect(part).to.be.near(0.7, 1e-4)
			local _, least = BuildScene.pickView({ 0.01 })
			expect(least).to.be.near(0.2, 1e-4)
		end)
	end)

	describe("BuildScene on a real thing (sceneReal, issue 3979)", function()
		local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, BuildScene.REAL_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuildScene.REAL_FLAG]).to.equal(true)
		end)
		it("has no real thing for any build while the switch is off", function()
			for _, id in { "SecondTub", "ThirdTub", "FourthTub", "Dryer" } do
				expect(BuildScene.subjectOf(id)).to.equal(nil)
			end
		end)
		it("frames a thing that is worked on closer than one that drops in", function()
			expect(BuildScene.REAL_DROP < 10).to.equal(true)
		end)
		it("puffs dust on beats that all land before the work ends", function()
			local workEnd = BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.WORK
			for j = 1, BuildScene.REAL_PUFFS do
				expect((BuildScene.pieceFall(workEnd, j, BuildScene.REAL_PUFFS))).to.equal(1)
			end
			expect((BuildScene.pieceFall(BuildScene.IN, 1, BuildScene.REAL_PUFFS))).to.equal(0)
		end)
		it("knows the wash tub stands on its mat, and not on a jug at its rim", function()
			-- a thing's middle is given in the build's own box
			local matSize = Vector3.new(9, 0.2, 9)
			local tubSize = Vector3.new(6, 5, 5)
			expect(BuildScene.standsOn(Vector3.new(0, 2.4, 0), matSize, tubSize)).to.equal(true)
			-- the jug sits on the tub: the tub's underside is far under the jug's top
			expect(BuildScene.standsOn(Vector3.new(2, -0.5, -2), Vector3.one, tubSize)).to.equal(
				false
			)
			-- a tub beside a rug, and a lamp hanging well over one, do not stand on it
			expect(BuildScene.standsOn(Vector3.new(12, 2.4, 0), matSize, tubSize)).to.equal(false)
			expect(BuildScene.standsOn(Vector3.new(0, 12, 0), matSize, tubSize)).to.equal(false)
		end)
		it("ships the scenes for builds with no model behind their own switch, off", function()
			expect(table.find(LiveFlags.KEYS, BuildScene.EACH_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[BuildScene.EACH_FLAG]).to.equal(true)
			for _, id in { "CatHotel", "HotelRoom3", "HotelRoom4", "Rinser2", "TubLook1" } do
				expect(BuildScene.subjectOf(id)).to.equal(nil)
			end
		end)
		it("boxes a place with no model big enough to frame and walk round", function()
			expect(BuildScene.SPOT_SIZE.X >= 4 and BuildScene.SPOT_SIZE.Y >= 3).to.equal(true)
		end)
		it("finds the wash tub by the name every tub look keeps", function()
			local Effects = Client:WaitForChild("Effects")
			local TubLife = require(Effects:WaitForChild("TubLife")) :: any
			expect(BuildScene.TUB_NAME).to.equal(TubLife.TUB_NAME)
		end)
	end)

	describe(
		"BuildScene on a wallpaper that goes on by itself (wallpaperOn, issue 3994)",
		function()
			it("waits for no wallpaper while the switch is off", function()
				expect(BuildScene.arrivesLate("BubbleWallpaper")).to.equal(false)
				expect(BuildScene.LATE_WAIT > 0 and BuildScene.LATE_WAIT <= 5).to.equal(true)
			end)
			it(
				"cuts a long wall into stretches a shot can frame, each the wall's full height",
				function()
					local side = BuildScene.stretches(Vector3.new(0.04, 16.1, 48), 16, 8)
					expect(#side).to.equal(3)
					expect(side[1].size.Z).to.equal(16)
					expect(side[1].size.Y).to.equal(16.1)
					expect(side[1].at.Z).to.equal(-16)
					expect(side[2].at.Z).to.equal(0)
					expect(side[3].at.Z).to.equal(16)
					local back = BuildScene.stretches(Vector3.new(33, 16.05, 0.04), 16, 8)
					expect(#back).to.equal(2)
					expect(back[1].size.X).to.equal(16.5)
					expect(back[1].at.X + back[2].at.X).to.equal(0)
				end
			)
			it("frames a short wall whole and no strip over a door or beside a window", function()
				local short = BuildScene.stretches(Vector3.new(9, 16.05, 0.04), 16, 8)
				expect(#short).to.equal(1)
				expect(short[1].size.X).to.equal(9)
				expect(#BuildScene.stretches(Vector3.new(20.84, 2.85, 0.04), 16, 8)).to.equal(0)
				expect(#BuildScene.stretches(Vector3.new(1.83, 16.05, 0.04), 16, 8)).to.equal(0)
			end)
			it("tries a few stretches of wall and each is about as wide as it is tall", function()
				expect(BuildScene.WALL_TRIES >= 2 and BuildScene.WALL_TRIES <= 6).to.equal(true)
				expect(BuildScene.WALL_SHOW >= BuildScene.WALL_MIN).to.equal(true)
			end)
		end
	)
	describe("builds bought at once (buildInstant, issue 4733)", function()
		local BuildOpen = require(Client:WaitForChild("Effects"):WaitForChild("BuildOpen")) :: any
		it("holds a few builds in the row and shortens the scenes while one waits", function()
			expect(BuildScene.QUEUE >= 2).to.equal(true)
			expect(BuildScene.HURRY > 1 and BuildScene.HURRY <= 2).to.equal(true)
			-- three builds in a row are over in under twelve seconds
			local three = 2 * BuildScene.total() / BuildScene.HURRY + BuildScene.total()
			expect(three < 12).to.equal(true)
		end)
		it("lets the last of a full row play before its turn runs out", function()
			expect(BuildScene.TURN_WAIT > BuildScene.levelTotal()).to.equal(true)
		end)
		it("opens the bare back door inside the work, wide open before the sparkles", function()
			expect(BuildScene.DOOR_AT > 0).to.equal(true)
			expect(BuildScene.DOOR_AT + BuildOpen.SWING + BuildOpen.LEAF_FADE <= BuildScene.WORK).to.equal(
				true
			)
		end)
	end)
end
