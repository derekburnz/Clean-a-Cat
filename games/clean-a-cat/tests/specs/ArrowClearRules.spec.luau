--!strict
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Rules = require(ReplicatedStorage.Shared.ArrowClearRules)

	local function zone(x1: number, y1: number, x2: number, y2: number, paid: boolean?)
		return { min = Vector2.new(x1, y1), max = Vector2.new(x2, y2), paid = paid == true }
	end
	local HALF = Vector2.new(20, 20)

	describe("ArrowClearRules (arrowClear)", function()
		it("lets one arrow show at a time, the guide's first", function()
			expect(Rules.free("guide", { edge = true, finger = true })).to.equal(true)
			expect(Rules.free("edge", { guide = true })).to.equal(false)
			expect(Rules.free("edge", { finger = true })).to.equal(true)
			expect(Rules.free("finger", { edge = true })).to.equal(false)
			expect(Rules.free("pickup", { finger = true })).to.equal(false)
			expect(Rules.free("pickup", { finger = false })).to.equal(true)
		end)

		it("knows a Robux price", function()
			expect(Rules.isPrice("99 Robux")).to.equal(true)
			expect(Rules.isPrice("\u{E002}99")).to.equal(true)
			expect(Rules.isPrice("Upgrade")).to.equal(false)
		end)

		it("leaves an arrow alone where nothing is under it", function()
			local at = Vector2.new(300, 200)
			local spot =
				Rules.nudge(at, HALF, { zone(0, 0, 50, 50) }, HALF, Vector2.new(680, 300), 6)
			expect(spot).to.equal(at)
		end)

		it("moves an arrow off the starter pack the least way", function()
			-- the tablet of the bug run: the ad at the right edge, the arrow on its price
			local ad = zone(840, 210, 970, 380, true)
			local spot = Rules.nudge(
				Vector2.new(919, 388),
				HALF,
				{ ad },
				Vector2.new(20, 109),
				Vector2.new(963, 450),
				6
			) :: Vector2
			expect(spot.X).to.equal(919)
			expect(spot.Y).to.equal(406)
		end)

		it("gives up a free spot before a paid one, and hides with neither", function()
			local least, most = Vector2.new(20, 20), Vector2.new(80, 80)
			local full = zone(0, 0, 100, 100)
			local paid = zone(0, 0, 100, 40, true)
			local spot = Rules.nudge(Vector2.new(50, 30), HALF, { full, paid }, least, most, 6)
			expect((spot :: Vector2).Y).to.equal(66)
			expect(
				Rules.nudge(
					Vector2.new(50, 30),
					HALF,
					{ zone(0, 0, 100, 100, true) },
					least,
					most,
					6
				)
			).to.equal(nil)
		end)

		it("points at Upgrade from below when Shop and Index stand beside it", function()
			local min, max = Vector2.new(103, 62), Vector2.new(160, 100)
			local row = { zone(52, 62, 92, 100), zone(174, 62, 214, 100) }
			local screen = Vector2.new(671, 302)
			local side, share = Rules.side(min, max, screen, 38, 10, row, "right")
			expect(side).to.equal("below")
			expect(share).to.equal(1)
			local free = Rules.side(min, max, screen, 38, 10, {}, "right")
			expect(free).to.equal("right")
		end)

		it("leans over its own picture when neighbours wall it in", function()
			-- the console's Shop button: the screen's edge at the left, Roblox's icons over it
			local min, max = Vector2.new(20, 70), Vector2.new(120, 186)
			local walls = { zone(0, 0, 184, 58), zone(140, 70, 240, 186), zone(20, 188, 120, 300) }
			local side, share, lean =
				Rules.side(min, max, Vector2.new(1920, 1080), 84, 20, walls, "right")
			expect(side).to.equal("right")
			expect(share).to.equal(0.75)
			expect(lean).to.equal(83)
			-- not over its own words: then the side that covers least
			local words = { zone(20, 100, 120, 160) }
			local _, _, none =
				Rules.side(min, max, Vector2.new(1920, 1080), 84, 20, walls, "right", words)
			expect(none).to.equal(0)
		end)

		it("leans over a phone button's picture, clear of its caption", function()
			local min, max = Vector2.new(16, 71), Vector2.new(61, 118)
			local walls = { zone(0, 0, 184, 58), zone(78, 71, 123, 118), zone(12, 121, 64, 168) }
			local words = { zone(21, 104, 55, 118) }
			local side, share, lean, lift =
				Rules.side(min, max, Vector2.new(844, 390), 48, 12, walls, "right", words)
			expect(side).to.equal("right")
			expect(share).to.equal(0.5)
			expect(lean).to.equal(36)
			expect(lift).to.equal(7)
		end)

		it("stands on a corner of a walled in button, when asked, and only then", function()
			-- a phone's Build: Shop, Index and Pets round it, Roblox's icons over it
			local min, max = Vector2.new(133, 71), Vector2.new(168, 118)
			local walls = {
				zone(0, 0, 211, 54),
				zone(66, 71, 104, 118),
				zone(196, 71, 234, 118),
				zone(133, 121, 166, 168),
			}
			local screen = Vector2.new(844, 390)
			local side, share, lean, _, covered =
				Rules.side(min, max, screen, 36, 9, walls, "right", nil, true)
			expect(side).to.equal("belowRight")
			expect(share).to.equal(1)
			expect(lean).to.equal(0)
			expect(covered).to.equal(0)
			expect(Rules.side(min, max, screen, 36, 9, walls, "belowRight", nil, true)).to.equal(
				"belowRight"
			)
			expect(Rules.side(min, max, screen, 36, 9, walls, "right")).never.to.equal("belowRight")
			-- a free side still comes first, also for an arrow that stood on a corner
			expect(Rules.side(min, max, screen, 36, 9, {}, "right", nil, true)).to.equal("right")
			expect(Rules.side(min, max, screen, 36, 9, {}, "belowLeft", nil, true)).to.equal("left")
			-- the edge an arrow points at: the middle of a side, or the corner
			local half = Vector2.new(10, 20)
			expect(Rules.edge("right", half)).to.equal(Vector2.new(10, 0))
			expect(Rules.edge("belowLeft", half)).to.equal(Vector2.new(-10, 20))
		end)

		it("says how much it covers where it stands", function()
			local min, max = Vector2.new(100, 100), Vector2.new(140, 140)
			local screen = Vector2.new(240, 240)
			local _, _, _, _, clear = Rules.side(min, max, screen, 60, 10, {}, "right")
			expect(clear).to.equal(0)
			local walls = {
				zone(145, 0, 240, 240),
				zone(0, 0, 95, 240),
				zone(0, 145, 240, 240),
				zone(0, 0, 240, 95),
			}
			local side, _, _, _, covered = Rules.side(min, max, screen, 90, 10, walls, "right")
			expect(side).to.be.ok()
			expect(covered > 0).to.equal(true)
		end)

		it("never stands on a paid button or off the screen", function()
			local min, max = Vector2.new(10, 10), Vector2.new(60, 60)
			local screen = Vector2.new(200, 200)
			local side = Rules.side(
				min,
				max,
				screen,
				84,
				10,
				{ zone(60, 0, 120, 60, true), zone(0, 60, 60, 120) },
				"right"
			)
			expect(side).to.equal("below")
			local none = Rules.side(
				min,
				max,
				screen,
				84,
				10,
				{ zone(60, 0, 120, 60, true), zone(0, 60, 60, 120, true) },
				"right"
			)
			expect(none).to.equal(nil)
		end)
	end)
end
