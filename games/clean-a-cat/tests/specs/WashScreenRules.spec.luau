--!strict
return function()
	local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
	local WashScreenRules = require(game:GetService("ReplicatedStorage").Shared.WashScreenRules)

	describe("WashScreenRules", function()
		it("ships behind a switch that starts off", function()
			expect(table.find(LiveFlags.KEYS, WashScreenRules.FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WashScreenRules.FLAG]).to.equal(true)
			expect(WashScreenRules.on(function()
				return false
			end)).to.equal(false)
		end)

		it("counts a figure poking into the room through a wall", function()
			-- the counter cats have CanQuery off, so they are checked by place (Sync-Agent on PR 979)
			local spot = Vector3.new(0, 0, 0)
			local h = WashScreenRules.HALF
			expect(WashScreenRules.reaches(Vector3.new(0, 2, -(h + 0.5)), 1, spot)).to.equal(true)
			expect(WashScreenRules.reaches(Vector3.new(0, 2, -(h + 5)), 1, spot)).to.equal(false)
			expect(WashScreenRules.reaches(Vector3.new(4, 2, 4), 0.5, spot)).to.equal(true)
		end)

		it("keeps the wash camera inside the room", function()
			-- the scene's camera: about 6 studs out and 4.5 up from the cat (Effects/WashCamera)
			local spot = Vector3.new(100, 2, -40)
			expect(WashScreenRules.inRoom(spot + Vector3.new(6, 4.5, 0), spot)).to.equal(true)
			expect(WashScreenRules.inRoom(spot + Vector3.new(0, 4.5, -6), spot)).to.equal(true)
			expect(WashScreenRules.HALF - 6 >= 2).to.equal(true)
		end)

		it(
			"hides what stands out from the tub and keeps the tub, the cat and its bubbles",
			function()
				local spot = Vector3.new(0, 0, 0)
				expect(WashScreenRules.keeps(Vector3.new(1, 2, 1), spot)).to.equal(true)
				expect(WashScreenRules.keeps(Vector3.new(0, 6, 3), spot)).to.equal(true)
				expect(WashScreenRules.keeps(Vector3.new(5, 1, 0), spot)).to.equal(false)
				expect(WashScreenRules.inRoom(Vector3.new(5, 1, 0), spot)).to.equal(true)
				expect(WashScreenRules.inRoom(Vector3.new(15, 1, 0), spot)).to.equal(false)
				expect(WashScreenRules.inRoom(Vector3.new(0, 20, 0), spot)).to.equal(false)
			end
		)

		it("never keeps a long part as the station's, with washClear (issue 1605)", function()
			local LiveFlags = require(game:GetService("ReplicatedStorage").Shared.LiveFlags)
			expect(table.find(LiveFlags.KEYS, WashScreenRules.CLEAR_FLAG)).to.be.ok()
			expect(LiveFlags.OFF_BY_DEFAULT[WashScreenRules.CLEAR_FLAG]).to.equal(true)
			local spot = Vector3.new(0, 0, 0)
			local near = Vector3.new(3, 4, 0) -- a side wall's middle, 3 studs from the fourth tub
			local wall = Vector3.new(1, 10, 34)
			local band = Vector3.new(0.3, 0.4, 34)
			local tub = Vector3.new(5.6, 2, 5.6) -- the 1.3x tub
			local dryer = Vector3.new(2, 7.2, 2)
			-- off: as before, the middle alone decides
			expect(WashScreenRules.keepsPart(near, wall, spot, false)).to.equal(true)
			-- on: the wall and its band go, the station's own pieces stay
			expect(WashScreenRules.keepsPart(near, wall, spot, true)).to.equal(false)
			expect(WashScreenRules.keepsPart(near, band, spot, true)).to.equal(false)
			expect(WashScreenRules.keepsPart(Vector3.new(0, 1, 0), tub, spot, true)).to.equal(true)
			expect(WashScreenRules.keepsPart(Vector3.new(1, 3, 1), dryer, spot, true)).to.equal(
				true
			)
			-- far parts are hidden either way
			expect(WashScreenRules.keepsPart(Vector3.new(6, 1, 0), tub, spot, true)).to.equal(false)
			expect(WashScreenRules.long(Vector3.new(12, 1, 1))).to.equal(false)
			expect(WashScreenRules.long(Vector3.new(12.1, 1, 1))).to.equal(true)
		end)

		it("frames the cat from the front at about eye level", function()
			local look = Vector3.new(10, 3, 5)
			local facing = Vector3.new(0, 0, -1) -- a cat facing -Z
			local from = WashScreenRules.frontFrom(look, facing, 8, 3.6)
			-- in front of his face, not off to a side
			expect(from.Z < look.Z - 7).to.equal(true)
			expect(math.abs(from.X - look.X) < 0.01).to.equal(true)
			-- at his eyes plus a little, so a gentle slope, not the old 38 degrees from above
			expect(math.abs(from.Y - (3.6 + WashScreenRules.EYE_ABOVE)) < 0.01).to.equal(true)
			expect(math.abs((from - look).Magnitude - 8) < 0.01).to.equal(true)
		end)

		it("holds the slope with no eyes and with eyes far above", function()
			local look = Vector3.new(0, 2, 0)
			local plain = WashScreenRules.frontFrom(look, Vector3.new(1, 0.5, 0), 6, nil)
			local rise = math.sin(math.rad(WashScreenRules.FRONT_PITCH)) * 6
			expect(math.abs(plain.Y - look.Y - rise) < 0.01).to.equal(true)
			expect(plain.X > 5).to.equal(true)
			local steep = WashScreenRules.frontFrom(look, Vector3.new(0, 0, 1), 6, 50)
			expect(steep.Y - look.Y <= math.sin(math.rad(WashScreenRules.MAX_PITCH)) * 6 + 1e-6).to.equal(
				true
			)
		end)

		it("frames the cat clear of the step dots and the tool tray (issue 924)", function()
			-- Sync-Agent's iPhone 13 numbers: a 3.15 stud box at field of view 50
			local d = WashScreenRules.frontDistance(3.15, 50)
			local screen = 2 * d * math.tan(math.rad(50) / 2) -- studs of screen height at that distance
			local share = 3.15 / screen
			expect(math.abs(share - WashScreenRules.FRONT_FILL) < 1e-6).to.equal(true)
			-- the box's top from the top of the screen: under the dots (about a third down), above half way
			local top = 0.5 + WashScreenRules.FRONT_DROP - share / 2
			expect(top > 0.3 and top < 0.45).to.equal(true)
			-- its bottom above the tool tray (the lowest fifth)
			expect(0.5 + WashScreenRules.FRONT_DROP + share / 2 < 0.8).to.equal(true)
			expect(
				math.abs(WashScreenRules.frontLookUp(d, 50) / screen - WashScreenRules.FRONT_DROP)
					< 1e-6
			).to.equal(true)
			-- the camera stays inside the room's walls, with a stud to spare past the tub
			expect(d + 1.5 + 1 < WashScreenRules.HALF).to.equal(true)
		end)
		describe("hintAnchor (hintOnCat, issue 2105)", function()
			local middle = Vector3.new(0, 2, 0)
			local head = Vector3.new(0, 3, -1.2) -- his face points -Z
			local toCamera = Vector3.new(0, 0.5, 6) -- the camera stands at +Z

			it("ships behind a switch that starts off", function()
				expect(table.find(LiveFlags.KEYS, WashScreenRules.HINT_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[WashScreenRules.HINT_FLAG]).to.equal(true)
			end)

			it("gives each hand step its body area and none to the others", function()
				expect(WashScreenRules.hintArea("scrub")).to.equal("mud")
				expect(WashScreenRules.hintArea("lather")).to.equal("body")
				expect(WashScreenRules.hintArea("rinse")).to.equal("foam")
				expect(WashScreenRules.hintArea("brush")).to.equal("back")
				expect(WashScreenRules.hintArea("claws")).to.equal(nil)
				expect(WashScreenRules.hintArea(nil)).to.equal(nil)
				expect(WashScreenRules.hintAnchor("claws", {}, middle, 2, head, toCamera)).to.equal(
					nil
				)
			end)

			it("puts the scrub on the mud patch that faces the camera", function()
				local back = Vector3.new(0, 2, -0.9)
				local front = Vector3.new(0.4, 1.8, 0.9)
				local at =
					WashScreenRules.hintAnchor("scrub", { back, front }, middle, 2, nil, toCamera)
				expect(at).to.equal(front)
			end)

			it("never puts the scrub on his face while other mud is left", function()
				local face = Vector3.new(0, 3, -0.6) -- faces the camera well, but on the face
				local side = Vector3.new(0.9, 2, 0)
				local at =
					WashScreenRules.hintAnchor("scrub", { face, side }, middle, 2, head, toCamera)
				expect(at).to.equal(side)
			end)

			it("moves the only mark left off his face", function()
				local face = Vector3.new(0, 3, -0.9)
				local at =
					WashScreenRules.hintAnchor("rinse", { face }, middle, 2, head, toCamera) :: Vector3
				expect((at - head).Magnitude >= WashScreenRules.FACE_CLEAR - 1e-6).to.equal(true)
			end)

			it("puts the lather on his middle and the brush a little over it", function()
				expect(WashScreenRules.hintAnchor("lather", {}, middle, 2, head, toCamera)).to.equal(
					middle
				)
				local brush =
					WashScreenRules.hintAnchor("brush", {}, middle, 2, head, toCamera) :: Vector3
				expect(math.abs(brush.Y - (middle.Y + WashScreenRules.BACK_UP * 2)) < 1e-6).to.equal(
					true
				)
			end)

			it("falls back to his body when the rinse has no foam left", function()
				expect(WashScreenRules.hintAnchor("rinse", {}, middle, 2, head, toCamera)).to.equal(
					middle
				)
			end)
		end)

		describe("washTubsHide (issue 4687)", function()
			local SpaLayout = require(game:GetService("ReplicatedStorage").Shared.SpaLayout)

			it("ships behind its own switch that starts off", function()
				expect(WashScreenRules.TUBS_FLAG).to.equal("washTubsHide")
				expect(table.find(LiveFlags.KEYS, WashScreenRules.TUBS_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[WashScreenRules.TUBS_FLAG]).to.equal(true)
			end)

			it("clears Lou's stand out of the room on every plot of the ring", function()
				-- in the walk-in room his stand is 12 studs left of the tub and 10.8 behind it: in the room's corner
				local tubAt = (SpaLayout.plotSpotFor("SpotTub", true, true) :: any).position
				local louAt = (
					SpaLayout.standSpotFor("SpotWorkerLou", true, true, true, true) :: any
				).position
				local missed = 0
				for slot = 1, SpaLayout.PLOT_COUNT do
					local pivot, yaw = SpaLayout.slotPose(slot, true)
					local tub = pivot + SpaLayout.turn(tubAt, yaw)
					local lou = pivot + SpaLayout.turn(louAt, yaw)
					local ahead = SpaLayout.turn(Vector3.new(0, 0, -1), yaw)
					if not WashScreenRules.inRoom(lou, tub) then
						missed += 1 -- the fault: looked for along the world's axes, he is not in the room
					end
					expect(WashScreenRules.inRoom(WashScreenRules.turned(lou, tub, ahead), tub)).to.equal(
						true
					)
				end
				expect(missed).to.equal(4)
			end)

			it("turns a point round the spot and changes nothing in an unturned room", function()
				local spot = Vector3.new(10, 1, 20)
				local point = Vector3.new(13, 4, 25)
				local same = WashScreenRules.turned(point, spot, Vector3.new(0, 0, -1))
				expect((same - point).Magnitude < 1e-6).to.equal(true)
				-- a room that faces +X: 3 along X is 3 ahead of it (-Z), 5 along Z is 5 to its right (+X)
				local turned = WashScreenRules.turned(point, spot, Vector3.new(2, 0.5, 0))
				expect((turned - Vector3.new(15, 4, 17)).Magnitude < 1e-6).to.equal(true)
				-- no way to face: left as it is
				expect(WashScreenRules.turned(point, spot, Vector3.new(0, 1, 0))).to.equal(point)
			end)
		end)

		describe("washStage (issue 2619)", function()
			it("ships behind its own switch that starts off", function()
				expect(table.find(LiveFlags.KEYS, WashScreenRules.STAGE_FLAG)).to.be.ok()
				expect(LiveFlags.OFF_BY_DEFAULT[WashScreenRules.STAGE_FLAG]).to.equal(true)
			end)

			it(
				"never counts a helper's water, tool or puff as the wash's own on the stage",
				function()
					for _, name in
						{
							"CleanACat_Fx_HelperWater",
							"CleanACat_Fx_HelperWaterEnd",
							"CleanACat_Fx_HelperTool",
							"CleanACat_Fx_HelperPuff",
							"CleanACat_Fx_CounterCrate",
						}
					do
						expect(WashScreenRules.washFx(name, false)).to.equal(true) -- as before, switch off
						expect(WashScreenRules.washFx(name, true)).to.equal(false)
					end
				end
			)

			it("keeps the wash's own effects", function()
				for _, name in
					{ "CleanACat_Fx_FoamClump", "CleanACat_Fx_Photo", "CleanACat_Fx_LatherBubble" }
				do
					expect(WashScreenRules.washFx(name, true)).to.equal(true)
				end
				expect(WashScreenRules.washFx("PH_SpaPrototype", true)).to.equal(false)
			end)

			it(
				"counts only a marked model as the wash's own, with washToolSeen on (issue 2814)",
				function()
					expect(WashScreenRules.TOOL_FLAG).to.equal("washToolSeen")
					expect(WashScreenRules.ownMark(true, true)).to.equal(true)
					expect(WashScreenRules.ownMark(true, false)).to.equal(false)
					expect(WashScreenRules.ownMark(nil, true)).to.equal(false)
					expect(WashScreenRules.ownMark("yes", true)).to.equal(false)
				end
			)

			it("knows a figure by its name", function()
				expect(WashScreenRules.figureName("CleanACat_NPC_Staff_1")).to.equal(true)
				expect(WashScreenRules.figureName("CleanACat_NPC_Customer_3")).to.equal(true)
				expect(WashScreenRules.figureName("CleanACat_Cat_Tabby")).to.equal(true)
				expect(WashScreenRules.figureName("CleanACat_FetchHeld")).to.equal(true)
				expect(WashScreenRules.figureName("CleanACat_CarriedCat")).to.equal(false) -- the player's own
				expect(WashScreenRules.figureName("CleanACat_WashRoom")).to.equal(false)
			end)

			it(
				"sets the opening's kitten down under a name the wash screen leaves alone (sudsHop, issue 4130)",
				function()
					-- the bug: by his asset's name he is a figure, hidden the moment the room appears
					local loaf = "CleanACat_Cat_Suds_Dirty_Loaf"
					expect(WashScreenRules.figureName(loaf)).to.equal(true)
					expect(WashScreenRules.SUDS_HOP_FLAG).to.equal("sudsHop")
					expect(WashScreenRules.heldName(loaf, false)).to.equal(loaf)
					-- the fix: he hops in as a customer's carried cat does, which is no figure
					local name = WashScreenRules.heldName(loaf, true)
					expect(name).to.equal(WashScreenRules.CARRIED)
					expect(name).to.equal("CleanACat_CarriedCat")
					expect(WashScreenRules.figureName(name)).to.equal(false)
				end
			)
		end)
	end)
end
