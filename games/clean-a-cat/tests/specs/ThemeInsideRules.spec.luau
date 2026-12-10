--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
	local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))
	local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))

	local function box(
		cx: number,
		cy: number,
		cz: number,
		sx: number,
		sy: number,
		sz: number
	): ThemeInsideRules.Box
		local middle = Vector3.new(cx, cy, cz)
		local half = Vector3.new(sx, sy, sz) / 2
		return { min = middle - half, max = middle + half }
	end

	-- the walk-in plot's shell walls as measured on CleanACat_Area_SpaPlotInside (2026-12-10)
	local WALLS = {
		box(24.5, 6.47, 8, 1, 12.1, 49.98),
		box(-24.5, 6.47, 8, 1, 12.1, 49.98),
		box(23.05, 6.47, -16.5, 2.9, 12.05, 1),
		box(11.2, 1.88, -16.5, 20.84, 2.85, 1),
		box(-0.12, 6.47, -16.5, 1.83, 12.05, 1),
		box(-23.75, 6.47, -16.5, 1.5, 12.05, 1),
		box(19.75, 6.47, 32.5, 9.5, 12.05, 1),
		box(12, 10.99, 32.5, 6.04, 2.99, 1), -- over the back door
		box(3, 6.47, 32.5, 12, 12.05, 1),
		box(-17.75, 6.47, 32.5, 13.5, 12.05, 1),
	}
	local SHELL = ThemeOutsideRules.shell(WALLS) :: ThemeInsideRules.Box
	local function inners(): { ThemeInsideRules.Inner }
		local list: { ThemeInsideRules.Inner } = {}
		for _, wall in WALLS do
			local inner = ThemeInsideRules.inner(wall, SHELL)
			if inner then
				table.insert(list, inner)
			end
		end
		return list
	end
	local ROOM = ThemeInsideRules.room(inners()) :: ThemeInsideRules.Box

	local function inside(p: ThemeInsideRules.Piece): boolean
		local reach = math.max(p.size.X, p.size.Y, p.size.Z) / 2
		return p.at.X > ROOM.min.X - reach
			and p.at.X < ROOM.max.X + reach
			and p.at.Z > ROOM.min.Z - reach
			and p.at.Z < ROOM.max.Z + reach
			and p.at.Y > ROOM.min.Y
			and p.at.Y < ROOM.max.Y + reach
	end

	describe("ThemeInsideRules", function()
		it(
			"knows only looks the game has, and leaves the Bubble wallpaper to its own paper",
			function()
				for item in ThemeInsideRules.INSIDE do
					expect(PassWearRules.known(PassWearRules.THEME, item)).to.equal(true)
				end
				for item in ThemeInsideRules.DECOR do
					expect(PassWearRules.known(PassWearRules.THEME, item)).to.equal(true)
				end
				expect(ThemeInsideRules.wallColor("Mint") ~= nil).to.equal(true)
				expect(ThemeInsideRules.wallColor("BubbleWallpaper")).to.equal(nil)
				expect(ThemeInsideRules.wallColor(nil)).to.equal(nil)
				expect(ThemeInsideRules.decor("Wreath")).to.equal("wreath")
				expect(ThemeInsideRules.decor("StringLights")).to.equal("lights")
				expect(ThemeInsideRules.decor("SnowyRoof")).to.equal("snow")
				expect(ThemeInsideRules.decor("Mint")).to.equal(nil)
			end
		)

		it("lays every skin on a wall's room side", function()
			local list = inners()
			expect(#list).to.equal(#WALLS)
			local right = ThemeInsideRules.inner(WALLS[1], SHELL) :: ThemeInsideRules.Inner
			expect(right.side).to.equal("right")
			expect(right.skin.max.X).to.be.near(24, 0.001)
			expect(right.skin.min.X).to.be.near(24 - ThemeInsideRules.SKIN, 0.001)
			local front = ThemeInsideRules.inner(WALLS[3], SHELL) :: ThemeInsideRules.Inner
			expect(front.side).to.equal("front")
			expect(front.skin.min.Z).to.be.near(-16, 0.001)
			local back = ThemeInsideRules.inner(WALLS[7], SHELL) :: ThemeInsideRules.Inner
			expect(back.side).to.equal("back")
			expect(back.skin.max.Z).to.be.near(32, 0.001)
			-- a thick block is no wall
			expect(ThemeInsideRules.inner(box(0, 1, 8, 6, 2, 6), SHELL)).to.equal(nil)
		end)

		it("finds the room between the inner faces", function()
			expect(ROOM.min.X).to.be.near(-24, 0.001)
			expect(ROOM.max.X).to.be.near(24, 0.001)
			expect(ROOM.min.Z).to.be.near(-16, 0.001)
			expect(ROOM.max.Z).to.be.near(32, 0.001)
			expect(ThemeInsideRules.room({})).to.equal(nil)
		end)

		it("strings lights inside the room and steps round a shelf", function()
			local all = ThemeInsideRules.lights(ROOM, {})
			local bulbs = 0
			for _, p in all do
				expect(inside(p)).to.equal(true)
				if p.neon then
					bulbs += 1
				end
			end
			expect(bulbs >= 80).to.equal(true)
			local shelf = box(23.4, 10.5, 12, 1.4, 2.5, 6) -- like the tier 3 shelf on the right wall
			local some = ThemeInsideRules.lights(ROOM, { shelf })
			expect(#some < #all).to.equal(true)
			for _, p in some do
				local clear = p.at.X < 22.5
					or p.at.Y > 11.9
					or p.at.Z < 8.5
					or p.at.Z > 15.5
					or p.at.X > 24.5
				expect(clear or p.name == "CleanACat_Theme_Inside_Clip").to.equal(true)
			end
		end)

		it("hangs icicles under the top and snowflakes back from the counter", function()
			for _, p in ThemeInsideRules.icicles(ROOM, {}) do
				expect(inside(p)).to.equal(true)
				expect(p.at.Y < ROOM.max.Y - ThemeInsideRules.ICICLE_DROP).to.equal(true)
			end
			local flakes = ThemeInsideRules.snowflakes(ROOM, {})
			expect(#flakes > 0).to.equal(true)
			for _, p in flakes do
				expect(inside(p)).to.equal(true)
				expect(p.at.Z > ROOM.min.Z + 0.4 * (ROOM.max.Z - ROOM.min.Z)).to.equal(true)
			end
			expect(#flakes <= 14 * ThemeInsideRules.FLAKE_MAX).to.equal(true)
			-- a chandelier where the first snowflake would hang: none hangs in it
			local first = flakes[1].at
			local lamp = box(first.X, first.Y, first.Z, 3, 4, 3)
			for _, p in ThemeInsideRules.snowflakes(ROOM, { lamp }) do
				local away = math.abs(p.at.X - first.X) > 1.5 or math.abs(p.at.Z - first.Z) > 1.5
				expect(away or p.name == "CleanACat_Theme_Inside_Thread").to.equal(true)
			end
		end)

		it("hangs wreaths on whole walls, not over a door or wall art", function()
			local spots = ThemeInsideRules.wreathSpots(inners(), ROOM, {})
			expect(#spots).to.equal(6)
			for _, spot in spots do
				if spot.normal.Z < 0 then
					expect(spot.at.Z).to.be.near(32, 0.001)
					-- the back door is under the piece at x 9 to 15
					expect(spot.at.X + 2 <= 9 or spot.at.X - 2 >= 15).to.equal(true)
				else
					expect(math.abs(spot.at.X)).to.be.near(24, 0.001)
				end
			end
			local art = box(3, 7, 31.9, 4, 4, 0.3)
			for _, spot in ThemeInsideRules.wreathSpots(inners(), ROOM, { art }) do
				if spot.normal.Z < 0 then
					expect(math.abs(spot.at.X - 3) >= 4).to.equal(true)
				end
			end
		end)
	end)
end
