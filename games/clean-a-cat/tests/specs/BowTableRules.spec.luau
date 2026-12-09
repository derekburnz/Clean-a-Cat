--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BowTableRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BowTableRules"))

return function()
	describe("BowTableRules.spot", function()
		it("puts three bows on a stand each, left to right (issue 1720)", function()
			expect(BowTableRules.spot(1, 3)).to.equal(1)
			expect(BowTableRules.spot(2, 3)).to.equal(2)
			expect(BowTableRules.spot(3, 3)).to.equal(3)
			expect(BowTableRules.spotName(3, 3)).to.equal("BowSpot3")
		end)

		it("puts one bow on the middle stand and two on the outer ones", function()
			expect(BowTableRules.spot(1, 1)).to.equal(2)
			expect(BowTableRules.spotName(1, 1)).to.equal("BowSpot2")
			expect(BowTableRules.spot(1, 2)).to.equal(1)
			expect(BowTableRules.spot(2, 2)).to.equal(3)
		end)

		it("keeps a bow on a real stand whatever it is handed", function()
			expect(BowTableRules.spot(9, 3)).to.equal(3)
			expect(BowTableRules.spot(0, 3)).to.equal(1)
			expect(BowTableRules.spot(2, 9)).to.equal(2)
			expect(BowTableRules.spot(2, 0)).to.equal(2)
			expect(BowTableRules.spot(0 / 0, 3)).to.equal(2)
			expect(BowTableRules.spot(1, 0 / 0)).to.equal(2)
		end)
	end)

	describe("BowTableRules.front (bowTableSeen, issue 1868)", function()
		-- where a point `ahead` studs along the flat look, `side` to the right and `above` under the camera lands on
		-- the screen, as shares of its width and height
		local function seen(
			ahead: number,
			side: number,
			above: number,
			pitch: number,
			fov: number,
			viewport: Vector2
		): (number, number)
			local t = math.tan(math.rad(fov) / 2)
			local depth = ahead * math.cos(pitch) + above * math.sin(pitch)
			local up = ahead * math.sin(pitch) - above * math.cos(pitch)
			local y = 0.5 - up / (2 * depth * t)
			local x = 0.5 + side / (2 * depth * t * viewport.X / viewport.Y)
			return x, y
		end

		it("is off by default", function()
			local LiveFlags =
				require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags"))
			expect(LiveFlags.OFF_BY_DEFAULT[BowTableRules.SEEN_FLAG]).to.equal(true)
		end)

		it(
			"lands the middle stand on the same screen line on a phone, a laptop and a tablet",
			function()
				local pitch, fov, above = math.rad(6), 50, 1.7
				for _, viewport in
					{ Vector2.new(844, 390), Vector2.new(1366, 768), Vector2.new(1024, 768) }
				do
					local ahead, side = BowTableRules.front(above, pitch, fov, viewport, 10.7)
					expect(ahead ~= nil and side ~= nil).to.equal(true)
					local x, y = seen(ahead :: number, side :: number, above, pitch, fov, viewport)
					expect(y).to.be.near(BowTableRules.FRONT_Y, 1e-3)
					-- left of the middle, and never nearer the left edge than FRONT_EDGE screen heights
					expect(x < 0.5).to.equal(true)
					expect(x * viewport.X >= BowTableRules.FRONT_EDGE * viewport.Y - 0.5).to.equal(
						true
					)
					-- in front of the tub's rim and not on the lens
					expect((ahead :: number) >= BowTableRules.FRONT_LEAST).to.equal(true)
					expect((ahead :: number) <= 10.7 - BowTableRules.FRONT_CLEAR).to.equal(true)
				end
			end
		)

		it("sits FRONT_SIDE heights left on a wide screen and closer in on a narrow one", function()
			local pitch, fov, above = math.rad(6), 50, 1.7
			local wide = Vector2.new(844, 390)
			local ahead, side = BowTableRules.front(above, pitch, fov, wide, 10.7)
			local x = seen(ahead :: number, side :: number, above, pitch, fov, wide)
			expect((0.5 - x) * wide.X / wide.Y).to.be.near(BowTableRules.FRONT_SIDE, 1e-3)
			local narrow = Vector2.new(1024, 768)
			ahead, side = BowTableRules.front(above, pitch, fov, narrow, 10.7)
			x = seen(ahead :: number, side :: number, above, pitch, fov, narrow)
			expect(x * narrow.X / narrow.Y).to.be.near(BowTableRules.FRONT_EDGE, 1e-3)
		end)

		it(
			"stays clear of the tub when the camera is close, and of the lens when it is high",
			function()
				local ahead = BowTableRules.front(1.7, math.rad(6), 50, Vector2.new(844, 390), 6)
				expect(ahead).to.equal(BowTableRules.FRONT_LEAST) -- the cat is 6 studs off: 6 - CLEAR is under LEAST
				ahead = BowTableRules.front(0.2, math.rad(20), 50, Vector2.new(844, 390), 10.7)
				expect(ahead).to.equal(BowTableRules.FRONT_LEAST)
			end
		)

		it("gives nothing when the camera cannot see the stands there", function()
			local screen = Vector2.new(844, 390)
			expect(BowTableRules.front(0, math.rad(6), 50, screen, 10)).to.equal(nil) -- level with the bow
			expect(BowTableRules.front(-1, math.rad(6), 50, screen, 10)).to.equal(nil) -- under it
			expect(BowTableRules.front(1.7, math.rad(-40), 50, screen, 10)).to.equal(nil) -- looking up
			expect(BowTableRules.front(0 / 0, 0, 50, screen, 10)).to.equal(nil)
			expect(BowTableRules.front(1.7, 0, 50, Vector2.new(844, 0), 10)).to.equal(nil)
			expect(BowTableRules.front(1.7, 0, 0, screen, 10)).to.equal(nil)
		end)

		it(
			"pulses the outline between solid and OUTLINE_DIM, and holds it for Reduced Motion",
			function()
				expect(BowTableRules.outline(BowTableRules.RING_PULSE * 3 / 4, false)).to.be.near(
					0,
					1e-6
				)
				expect(BowTableRules.outline(BowTableRules.RING_PULSE / 4, false)).to.be.near(
					BowTableRules.OUTLINE_DIM,
					1e-6
				)
				expect(BowTableRules.outline(0.3, true)).to.equal(0)
				expect(BowTableRules.outline(0 / 0, false)).to.equal(0)
			end
		)
	end)

	describe("BowTableRules.pulse", function()
		it("swings the ring between 0.8 and 1, and holds it still for Reduced Motion", function()
			expect(BowTableRules.pulse(0, false)).to.be.near(0.9, 1e-6)
			expect(BowTableRules.pulse(BowTableRules.RING_PULSE / 4, false)).to.be.near(1, 1e-6)
			expect(BowTableRules.pulse(BowTableRules.RING_PULSE * 3 / 4, false)).to.be.near(
				0.8,
				1e-6
			)
			expect(BowTableRules.pulse(0.3, true)).to.equal(1)
			expect(BowTableRules.pulse(0 / 0, false)).to.equal(1)
		end)
	end)
	describe("BowTableRules.rightPan (toolTableRight)", function()
		it("keeps the shot still where the table fits, and slides it on a narrow screen", function()
			local fov = 50
			expect(BowTableRules.rightPan(9.2, fov, Vector2.new(1366, 768))).to.equal(0)
			expect(BowTableRules.rightPan(9.2, fov, Vector2.new(844, 390))).to.equal(0)
			local tablet = BowTableRules.rightPan(9.2, fov, Vector2.new(1024, 768))
			expect(tablet > 1 and tablet < 1.3).to.equal(true)
			-- the table's far end then sits RIGHT_EDGE inside the screen's right edge
			local t = math.tan(math.rad(fov) / 2)
			local depth = 9.2 - BowTableRules.RIGHT_FORWARD
			local farEnd = BowTableRules.RIGHT_GAP + BowTableRules.RIGHT_HALF - tablet
			expect(farEnd).to.be.near(
				1024 / 768 * t * depth - BowTableRules.RIGHT_EDGE * 2 * t * depth,
				1e-6
			)
		end)

		it("never slides more than RIGHT_PAN, and not at all for odd input", function()
			expect(BowTableRules.rightPan(4, 50, Vector2.new(1024, 768))).to.equal(
				BowTableRules.RIGHT_PAN
			)
			expect(BowTableRules.rightPan(0 / 0, 50, Vector2.new(1024, 768))).to.equal(0)
			expect(BowTableRules.rightPan(9, 0, Vector2.new(1024, 768))).to.equal(0)
			expect(BowTableRules.rightPan(9, 50, Vector2.new(0, 768))).to.equal(0)
			expect(BowTableRules.rightPan(0.2, 50, Vector2.new(1024, 768))).to.equal(0)
		end)
	end)

	describe("BowTableRules.seatDrop (bowSeat)", function()
		it(
			"lowers a short thing onto the stand's base and leaves a tall one resting on it",
			function()
				expect(BowTableRules.seatDrop(0.2)).to.be.near(0.36, 1e-6)
				expect(BowTableRules.seatDrop(0.56)).to.be.near(0, 1e-6)
				expect(BowTableRules.seatDrop(0.8)).to.be.near(-0.24, 1e-6)
				expect(BowTableRules.seatDrop(0 / 0)).to.equal(0)
			end
		)
	end)
end
