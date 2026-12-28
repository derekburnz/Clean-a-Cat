--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PassWearRules = require(Shared:WaitForChild("PassWearRules"))
	local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))

	local function box(
		cx: number,
		cy: number,
		cz: number,
		sx: number,
		sy: number,
		sz: number
	): ThemeOutsideRules.Box
		local middle = Vector3.new(cx, cy, cz)
		local half = Vector3.new(sx, sy, sz) / 2
		return { min = middle - half, max = middle + half }
	end

	-- the walk-in plot's shell as measured on CleanACat_Area_SpaPlotInside (2026-12-10)
	local RIGHT = box(24.5, 6.47, 8, 1, 12.1, 49.98)
	local LEFT = box(-24.5, 6.47, 8, 1, 12.1, 49.98)
	local FRONT_CORNER = box(23.05, 6.47, -16.5, 2.9, 12.05, 1)
	local FRONT_MIDDLE = box(-0.12, 6.47, -16.5, 1.83, 12.05, 1)
	local BACK = box(3, 6.47, 32.5, 12, 12.05, 1)
	local SHELL =
		ThemeOutsideRules.shell({ RIGHT, LEFT, FRONT_CORNER, FRONT_MIDDLE, BACK }) :: ThemeOutsideRules.Box

	describe("ThemeOutsideRules", function()
		it(
			"paints the awning stripes and pots for every wall look, nothing else (frontLooks, issue 3033)",
			function()
				for item in ThemeOutsideRules.PALETTES do
					expect(ThemeOutsideRules.stripe(item) ~= nil).to.equal(true)
				end
				for item in ThemeOutsideRules.FRONT_STRIPES do
					expect(ThemeOutsideRules.palette(item) ~= nil).to.equal(true)
				end
				expect(ThemeOutsideRules.stripe(nil)).to.equal(nil)
				expect(ThemeOutsideRules.stripe("SnowyRoof")).to.equal(nil)
				local mint = Color3.fromRGB(168, 230, 207)
				local cream = Color3.fromRGB(255, 249, 242)
				local pot = Color3.fromRGB(196, 122, 88)
				local canopy = "CleanACat_Area_SpaPlotInside_Show_Tier2_Outside_Canopy"
				local decor = "CleanACat_Area_SpaPlotInside_Show_Tier2_Outside_Decor"
				expect(ThemeOutsideRules.isFrontPiece(canopy, mint)).to.equal(true)
				expect(ThemeOutsideRules.isFrontPiece(canopy, cream)).to.equal(false)
				expect(ThemeOutsideRules.isFrontPiece(decor, pot)).to.equal(true)
				expect(ThemeOutsideRules.isFrontPiece(decor, Color3.fromRGB(95, 184, 90))).to.equal(
					false
				)
				-- the mint roof is not an awning
				expect(ThemeOutsideRules.isFrontPiece("CleanACat_Area_SpaPlotInside_Roof", mint)).to.equal(
					false
				)
			end
		)
		it("has a palette only for wall looks the game knows", function()
			for item in ThemeOutsideRules.PALETTES do
				expect(PassWearRules.known(PassWearRules.THEME, item)).to.equal(true)
			end
			expect(ThemeOutsideRules.palette("Mint") ~= nil).to.equal(true)
			expect(ThemeOutsideRules.palette("BubbleWallpaper") ~= nil).to.equal(true)
			expect(ThemeOutsideRules.palette("SnowyRoof")).to.equal(nil)
			expect(ThemeOutsideRules.palette(nil)).to.equal(nil)
		end)

		it("finds the shell's outer box", function()
			expect(SHELL.min.X).to.be.near(-25, 0.001)
			expect(SHELL.max.X).to.be.near(25, 0.001)
			expect(SHELL.min.Z).to.be.near(-17, 0.001)
			expect(SHELL.max.Z).to.be.near(33, 0.001)
			expect(ThemeOutsideRules.shell({})).to.equal(nil)
		end)

		it("lays the front skin on the street side and round the corner", function()
			local skin = ThemeOutsideRules.skin(FRONT_CORNER, SHELL)
			expect(skin ~= nil).to.equal(true)
			local s = skin :: ThemeOutsideRules.Skin
			expect(s.front).to.equal(true)
			expect(s.max.Z).to.be.near(-17, 0.001)
			expect(s.min.Z).to.be.near(-17 - ThemeOutsideRules.SKIN, 0.001)
			expect(s.max.X > SHELL.max.X + ThemeOutsideRules.SKIN).to.equal(true) -- past the side skin's face
			local middle = ThemeOutsideRules.skin(FRONT_MIDDLE, SHELL) :: ThemeOutsideRules.Skin
			expect(middle.min.X).to.be.near(-1.035, 0.001) -- not near a corner: its own width
		end)

		it("lays side and back skins outward, the sides stopping inside the front skin", function()
			local right = ThemeOutsideRules.skin(RIGHT, SHELL) :: ThemeOutsideRules.Skin
			expect(right.front).to.equal(false)
			expect(right.min.X).to.be.near(25, 0.001)
			expect(right.min.Z > SHELL.min.Z - ThemeOutsideRules.SKIN).to.equal(true)
			expect(right.min.Z < SHELL.min.Z).to.equal(true)
			local left = ThemeOutsideRules.skin(LEFT, SHELL) :: ThemeOutsideRules.Skin
			expect(left.max.X).to.be.near(-25, 0.001)
			local back = ThemeOutsideRules.skin(BACK, SHELL) :: ThemeOutsideRules.Skin
			expect(back.front).to.equal(false)
			expect(back.min.Z).to.be.near(33, 0.001)
		end)

		it(
			"dresses the hotel annex's outer walls and band, never a front skin (hotelLooks, issue 3619)",
			function()
				-- CleanACat_Area_HotelPlay's _Wall and _Bands parts in its own frame (2026-12-20 build); its open front
				-- stands against the spa's back wall at Z 0.48
				local walls = {
					box(12.5, 5.71, 13.04, 1, 12.52, 25.12),
					box(-36.5, 5.71, 13.04, 1, 12.52, 25.12),
					box(-12, 1.417, 25.2, 48.02, 3.926, 0.8),
					box(-12, 9.225, 25.2, 48.02, 5.49, 0.8),
					box(7.905, 4.93, 25.2, 8.21, 3.14, 0.796),
					box(-3.25, 4.93, 25.2, 8.9, 3.14, 0.796),
					box(-23.155, 4.93, 25.2, 25.71, 3.14, 0.796),
				}
				local shell = ThemeOutsideRules.shell(walls) :: ThemeOutsideRules.Box
				for _, wall in walls do
					local skin = ThemeOutsideRules.skin(wall, shell) :: ThemeOutsideRules.Skin
					expect(skin ~= nil).to.equal(true)
					expect(skin.front).to.equal(false)
					-- outward of the wall, never into the hotel's room
					local out = skin.min.X >= wall.max.X - 0.001
						or skin.max.X <= wall.min.X + 0.001
						or skin.min.Z >= wall.max.Z - 0.001
					expect(out).to.equal(true)
				end
				local mint = ThemeOutsideRules.palette("Mint") :: ThemeOutsideRules.Palette
				for _, band in
					{
						box(-12, 1.209, 25.68, 50.3, 3.55, 0.2),
						box(13.08, 1.21, 13.135, 0.2, 3.54, 25.11),
						box(-37.08, 1.21, 13.135, 0.2, 3.54, 25.11),
					}
				do
					expect(ThemeOutsideRules.paint(band, shell, mint)).to.equal(mint.front)
				end
				expect(ThemeOutsideRules.ANNEX_FLAG).to.equal("hotelLooks")
			end
		)
		it("skips inside walls and thick blocks", function()
			expect(ThemeOutsideRules.skin(box(10, 6, 8, 1, 12, 40), SHELL)).to.equal(nil)
			expect(ThemeOutsideRules.skin(box(0, 6, 10, 40, 12, 1), SHELL)).to.equal(nil)
			expect(ThemeOutsideRules.skin(box(20, 6, 20, 8, 12, 8), SHELL)).to.equal(nil)
		end)

		it("tells the outside trim and bands from the wainscot inside", function()
			expect(ThemeOutsideRules.outside(Vector3.new(11.2, 3.12, -17.1), SHELL)).to.equal(true) -- window trim
			expect(ThemeOutsideRules.outside(Vector3.new(25.08, 1.98, 8), SHELL)).to.equal(true) -- side band
			expect(ThemeOutsideRules.outside(Vector3.new(3, 1.98, 33.08), SHELL)).to.equal(true) -- back band
			expect(ThemeOutsideRules.outside(Vector3.new(23.92, 1.74, 8), SHELL)).to.equal(false) -- wainscot
			expect(ThemeOutsideRules.outside(Vector3.new(11.4, 1.75, -15.92), SHELL)).to.equal(
				false
			)
		end)
		it("paints outside panels the walls' colour and strips the accent (issue 2824)", function()
			local mint = ThemeOutsideRules.palette("Mint") :: ThemeOutsideRules.Palette
			-- the side wainscot band, 3 high on the right wall's outer face
			local band = box(25.08, 1.98, 8, 0.2, 3, 50)
			expect(ThemeOutsideRules.paint(band, SHELL, mint)).to.equal(mint.front)
			-- a corner post on the front
			expect(ThemeOutsideRules.paint(box(24.25, 6.48, -17.12, 1.3, 12, 0.3), SHELL, mint)).to.equal(
				mint.front
			)
			-- the cornice strip is trim
			expect(ThemeOutsideRules.paint(box(0, 11.71, -17.07, 50, 0.22, 0.23), SHELL, mint)).to.equal(
				mint.accent
			)
			-- a thin post between panels is trim
			expect(ThemeOutsideRules.isStrip(2, 0.09)).to.equal(true)
			expect(ThemeOutsideRules.isStrip(2, 3)).to.equal(false)
			-- the inside wainscot is not outside
			expect(ThemeOutsideRules.paint(box(23.92, 1.74, 8, 0.2, 2.5, 48), SHELL, mint)).to.equal(
				nil
			)
		end)

		it(
			"gives every wall look a roof a step deeper than its walls (roofLooks, issue 2998)",
			function()
				for item, palette in ThemeOutsideRules.PALETTES do
					local roof = ThemeOutsideRules.roof(palette)
					local k = ThemeOutsideRules.ROOF_SHADE
					local own = palette.roof -- (issue 4769) Moonbeam's sky: its butter walls would give a mustard
					expect(own ~= nil).to.equal(item == "Moonbeam")
					expect(roof.R).to.be.near(if own then own.R else palette.front.R * k, 1e-6)
					expect(roof.G).to.be.near(if own then own.G else palette.front.G * k, 1e-6)
					expect(roof.B).to.be.near(if own then own.B else palette.front.B * k, 1e-6)
					-- never the plot's own mint roof, so wearing a look always shows on the roof
					local mint = Color3.fromRGB(168, 230, 207)
					local same = math.abs(roof.R - mint.R)
						+ math.abs(roof.G - mint.G)
						+ math.abs(roof.B - mint.B)
					expect(same > 0.02).to.equal(true)
					expect(item ~= "").to.equal(true)
				end
			end
		)
	end)
end
