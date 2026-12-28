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
			"paints the ceiling and its beams for every wall look, nothing else (ceilingLooks, issue 3032)",
			function()
				for item in ThemeInsideRules.INSIDE do
					expect(ThemeInsideRules.ceiling(item) ~= nil).to.equal(true)
				end
				for item in ThemeInsideRules.CEILINGS do
					expect(ThemeInsideRules.wallColor(item) ~= nil).to.equal(true)
				end
				expect(ThemeInsideRules.ceiling(nil)).to.equal(nil)
				expect(ThemeInsideRules.ceiling("Wreath")).to.equal(nil)
				-- measured on CleanACat_Area_SpaPlotInside: a beam, a big plot bracket, a lamp rod, wall decor
				expect(ThemeInsideRules.isBeam(box(0, 12.26, 8, 48.1, 0.51, 0.62), ROOM)).to.equal(
					true
				)
				expect(ThemeInsideRules.isBeam(box(23.8, 11.9, 8, 0.54, 0.32, 0.44), ROOM)).to.equal(
					true
				)
				expect(ThemeInsideRules.isBeam(box(5, 11.5, 17, 0.1, 2, 0.1), ROOM)).to.equal(false)
				expect(ThemeInsideRules.isBeam(box(23.4, 11.2, -6, 1.18, 0.5, 0.9), ROOM)).to.equal(
					false
				)
				-- outside the room (a front canopy rail)
				expect(ThemeInsideRules.isBeam(box(11.4, 12.3, -17.1, 21.4, 0.3, 0.6), ROOM)).to.equal(
					false
				)
			end
		)
		it(
			"paints no beam or trim plain gold, which reads olive in the room (issue 4862)",
			function()
				local function gold(c: Color3): boolean
					local hue, saturation = c:ToHSV()
					return hue > 32 / 360 and hue < 65 / 360 and saturation > 0.4
				end
				expect(gold(Color3.fromRGB(242, 193, 78))).to.equal(true)
				for _, look in ThemeInsideRules.CEILINGS do
					expect(gold(look.beam)).to.equal(false)
				end
				for _, trim in ThemeInsideRules.TRIM do
					expect(gold(trim)).to.equal(false)
				end
			end
		)
		it("paints no wall a pale yellow, which reads olive in the shade (issue 4952)", function()
			local function olive(c: Color3): boolean
				local hue, saturation = c:ToHSV()
				return hue > 43 / 360 and hue < 80 / 360 and saturation > 0.3
			end
			expect(olive(Color3.fromRGB(250, 226, 140))).to.equal(true)
			for _, wall in ThemeInsideRules.INSIDE do
				expect(olive(wall)).to.equal(false)
			end
			for _, palette in ThemeOutsideRules.PALETTES do
				expect(olive(palette.front)).to.equal(false)
			end
		end)
		it(
			"knows only looks the game has, and papers every wall for the Bubble wallpaper (issue 2833)",
			function()
				for item in ThemeInsideRules.INSIDE do
					expect(PassWearRules.known(PassWearRules.THEME, item)).to.equal(true)
				end
				for item in ThemeInsideRules.DECOR do
					expect(PassWearRules.known(PassWearRules.THEME, item)).to.equal(true)
				end
				expect(ThemeInsideRules.wallColor("Mint") ~= nil).to.equal(true)
				expect(ThemeInsideRules.wallColor("BubbleWallpaper") ~= nil).to.equal(true)
				expect(ThemeInsideRules.decor("BubbleWallpaper")).to.equal("bubbles")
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
		it(
			"paints the inside wainscot, pilasters and rails with a wall look (issue 2824)",
			function()
				local wall = ThemeInsideRules.wallColor("Mint") :: Color3
				local trim = ThemeInsideRules.TRIM.Mint
				-- the wainscot panel on the right wall, a pilaster on the back wall
				expect(ThemeInsideRules.paint(box(23.92, 1.74, 8, 0.2, 2.5, 48), ROOM, "Mint")).to.equal(
					wall
				)
				expect(ThemeInsideRules.paint(box(7.5, 7.5, 31.98, 0.5, 8.78, 0.15), ROOM, "Mint")).to.equal(
					wall
				)
				-- the skirting, the crown band and a post between panels are trim
				expect(ThemeInsideRules.paint(box(23.89, 0.7, 8, 0.28, 0.44, 48), ROOM, "Mint")).to.equal(
					trim
				)
				expect(ThemeInsideRules.paint(box(-23.89, 12.22, 8, 0.29, 0.54, 48), ROOM, "Mint")).to.equal(
					trim
				)
				expect(ThemeInsideRules.paint(box(23.9, 1.93, -12, 0.22, 2.07, 0.09), ROOM, "Mint")).to.equal(
					trim
				)
				-- not a wall look, not on a wall, or the outside band: nothing
				expect(ThemeInsideRules.paint(box(23.92, 1.74, 8, 0.2, 2.5, 48), ROOM, "Wreath")).to.equal(
					nil
				)
				expect(ThemeInsideRules.paint(box(20, 9, 12, 1.3, 0.2, 6), ROOM, "Mint")).to.equal(
					nil
				)
				expect(ThemeInsideRules.paint(box(25.08, 1.98, 8, 0.2, 3, 50), ROOM, "Mint")).to.equal(
					nil
				)
			end
		)
		it(
			"spreads bubbles evenly over all four walls, clear of doors and the wainscot (issue 2833)",
			function()
				-- the right wall's wainscot, up to 3 over the foot
				local wainscot = box(23.7, 1.7, 8, 0.6, 2.6, 48)
				local pieces = ThemeInsideRules.bubbles(inners(), ROOM, { wainscot })
				local perSide: { [string]: number } = { front = 0, back = 0, left = 0, right = 0 }
				for _, p in pieces do
					expect(p.round).to.equal(true)
					expect(inside(p)).to.equal(true)
					local n = p.right
					local side = if n.Z > 0.5
						then "front"
						elseif n.Z < -0.5 then "back"
						elseif n.X > 0.5 then "left"
						else "right"
					if p.name == "CleanACat_Theme_Inside_Bubble" then
						perSide[side] += 1
						local r = p.size.Y / 2
						-- on the paper: its back sunk into the skin, never floating or behind it
						local back = if side == "front"
							then p.at.Z - p.size.X / 2 - ROOM.min.Z
							elseif side == "back" then ROOM.max.Z - (p.at.Z + p.size.X / 2)
							elseif side == "left" then p.at.X - p.size.X / 2 - ROOM.min.X
							else ROOM.max.X - (p.at.X + p.size.X / 2)
						expect(back > 0 and back < ThemeInsideRules.SKIN).to.equal(true)
						-- not over the front door's gap (x 0.78 to 21.62, up from 3.3)
						if side == "front" then
							local overDoor = p.at.X + r > 0.78
								and p.at.X - r < 21.62
								and p.at.Y - r < 9.5
							expect(overDoor and p.at.Y + r > 3.3).to.equal(false)
						end
						-- not behind the wainscot
						if side == "right" then
							expect(p.at.Y - r >= 3).to.equal(true)
						end
					end
				end
				-- the measured front is mostly door and windows
				for side, count in perSide do
					expect(count >= (if side == "front" then 4 else 12)).to.equal(true)
				end
				-- the side walls (48 long) carry about as many as each other
				expect(math.abs(perSide.left - perSide.right) <= perSide.left * 0.5).to.equal(true)
			end
		)

		it("gives every spa look something overhead (overheadLooks, issue 3073)", function()
			-- looks whose own model or inside pieces already hang from the ceiling: bunting, lanterns and a
			-- centrepiece (the CatPass and pack looks), lights, snowflakes, the advent star
			local hangsOwn = {
				Mint = true,
				Peach = true,
				Lilac = true,
				Moonbeam = true, -- CatPass season 2 (issue 4769)
				Rainbow = true,
				StarryNight = true,
				Disco = true,
				Royal = true,
				StringLights = true,
				SnowyRoof = true,
				AdventStar = true,
			}
			for _, item in PassWearRules.ITEMS.theme do
				if PassWearRules.isRoof("theme", item) then
					continue -- (roofSplit, issue 3924) a look's own overhead, worn apart (RoofLookRules.spec)
				end
				local overhead = ThemeInsideRules.overhead(item)
				expect(hangsOwn[item] == true or overhead ~= nil).to.equal(true)
				expect(hangsOwn[item] == true and overhead ~= nil).to.equal(false)
				if overhead then
					expect(overhead).to.equal(`CleanACat_Theme_{item}Overhead`)
				end
			end
			for item in ThemeInsideRules.OVERHEADS do
				expect(table.find(PassWearRules.ITEMS.theme, item) ~= nil).to.equal(true)
			end
			expect(ThemeInsideRules.overhead(nil)).to.equal(nil)
			expect(ThemeInsideRules.overhead("Mint")).to.equal(nil)
			-- the models are in Assets where the place has them (a Model in Studio, a `<name>.model` ModuleScript
			-- in cloudcheck)
			local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
			if assets and #assets:GetChildren() > 0 then
				for _, name in ThemeInsideRules.OVERHEADS do
					local found = assets:FindFirstChild(name)
						or assets:FindFirstChild(name .. ".model")
					expect(found ~= nil).to.equal(true)
				end
			end
		end)
	end)
end
