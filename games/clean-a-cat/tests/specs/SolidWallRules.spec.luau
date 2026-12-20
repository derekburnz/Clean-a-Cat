--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local SolidWallRules = require(Shared:WaitForChild("SolidWallRules"))

	local function box(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number)
		local middle = Vector3.new(cx, cy, cz)
		local half = Vector3.new(sx, sy, sz) / 2
		return { min = middle - half, max = middle + half }
	end

	-- the walk-in plot's shell and room as measured on CleanACat_Area_SpaPlotInside (2026-12-10)
	local SHELL = box(0, 6.47, 8, 50, 12.1, 50)
	local ROOM = { min = Vector3.new(-24, 0.42, -16), max = Vector3.new(24, 12.52, 32) }

	describe("SolidWallRules", function()
		it("paints every wall, panel and strip one colour inside and out (issue 2833)", function()
			local wall = SolidWallRules.WALL
			local strip = SolidWallRules.STRIP
			-- any shell wall, the pink front ones too
			expect(
				SolidWallRules.paint("_Wall", box(11.2, 1.88, -16.5, 20.84, 2.85, 1), SHELL, ROOM)
			).to.equal(wall)
			-- the outside band panel and its rail
			expect(SolidWallRules.paint("_Bands", box(25.08, 1.98, 8, 0.2, 3, 50), SHELL, ROOM)).to.equal(
				wall
			)
			expect(SolidWallRules.paint("_Bands", box(25.08, 3.6, 8, 0.25, 0.3, 50), SHELL, ROOM)).to.equal(
				strip
			)
			-- the inside wainscot and skirting
			expect(SolidWallRules.paint("_Bands", box(23.92, 1.74, 8, 0.2, 2.5, 48), SHELL, ROOM)).to.equal(
				wall
			)
			expect(SolidWallRules.paint("_Bands", box(23.89, 0.7, 8, 0.28, 0.44, 48), SHELL, ROOM)).to.equal(
				strip
			)
			-- a shelf out in the room keeps its own colour, and with no room only the outside is painted
			expect(SolidWallRules.paint("_Shell_Decor", box(20, 9, 12, 1.3, 0.2, 6), SHELL, ROOM)).to.equal(
				nil
			)
			expect(SolidWallRules.paint("_Bands", box(23.92, 1.74, 8, 0.2, 2.5, 48), SHELL, nil)).to.equal(
				nil
			)
			expect(wall ~= strip).to.equal(true)
		end)

		it(
			"paints the old VIP doorway fill's wainscot as the wall's, never its hotel side (wallFill, issue 3665)",
			function()
				local wall = SolidWallRules.WALL
				local strip = SolidWallRules.STRIP
				-- CleanACat_Area_VipDoorFill at SpotVipDoor (x -7, the middle of the back wall's thickness, z 32.5)
				-- its mint plank face, cap rail, baseboard and a groove, on the room side
				expect(SolidWallRules.fillPaint(box(-7, 1.74, 31.92, 8, 2.5, 0.2), ROOM)).to.equal(
					wall
				)
				expect(SolidWallRules.fillPaint(box(-7, 3.07, 31.88, 8.15, 0.26, 0.3), ROOM)).to.equal(
					strip
				)
				expect(SolidWallRules.fillPaint(box(-7, 0.71, 31.895, 8.06, 0.44, 0.29), ROOM)).to.equal(
					strip
				)
				expect(SolidWallRules.fillPaint(box(-11, 1.93, 31.9035, 0.09, 2.07, 0.217), ROOM)).to.equal(
					strip
				)
				-- the pink outside band and the hotel wing's lining on its back keep their own colours
				expect(SolidWallRules.fillPaint(box(-7, 1.98, 33.08, 8.06, 3, 0.2), ROOM)).to.equal(
					nil
				)
				expect(SolidWallRules.fillPaint(box(-7, 5.3, 33.105, 9.08, 9.5, 0.29), ROOM)).to.equal(
					nil
				)
				-- no closed room, nothing painted
				expect(SolidWallRules.fillPaint(box(-7, 1.74, 31.92, 8, 2.5, 0.2), nil)).to.equal(
					nil
				)
			end
		)
	end)
end
