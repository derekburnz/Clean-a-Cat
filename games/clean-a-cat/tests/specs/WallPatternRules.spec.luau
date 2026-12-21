--!strict
return function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))
	local ThemeInsideRules = require(Shared:WaitForChild("ThemeInsideRules"))
	local ThemeOutsideRules = require(Shared:WaitForChild("ThemeOutsideRules"))
	local WallPatternRules = require(Shared:WaitForChild("WallPatternRules"))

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

	-- the walk-in plot's shell walls as measured on CleanACat_Area_SpaPlotInside (2026-12-10), as in
	-- ThemeInsideRules.spec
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
	local INNERS: { ThemeInsideRules.Inner } = {}
	for _, wall in WALLS do
		local inner = ThemeInsideRules.inner(wall, SHELL)
		if inner then
			table.insert(INNERS, inner)
		end
	end
	local ROOM = ThemeInsideRules.room(INNERS) :: ThemeInsideRules.Box
	-- the right wall's wainscot, up to 3 over the foot
	local WAINSCOT = box(23.7, 1.7, 8, 0.6, 2.6, 48)

	local function sideOf(p: ThemeInsideRules.Piece): string
		local n = p.right
		return if n.Z > 0.5
			then "front"
			elseif n.Z < -0.5 then "back"
			elseif n.X > 0.5 then "left"
			else "right"
	end

	-- the piece's back, measured from the wall's inner face into the room
	local function back(p: ThemeInsideRules.Piece): number
		local side = sideOf(p)
		local depth = p.size.X / 2
		return if side == "front"
			then p.at.Z - depth - ROOM.min.Z
			elseif side == "back" then ROOM.max.Z - (p.at.Z + depth)
			elseif side == "left" then p.at.X - depth - ROOM.min.X
			else ROOM.max.X - (p.at.X + depth)
	end

	local function alongOf(p: ThemeInsideRules.Piece): number
		local side = sideOf(p)
		return if side == "front" or side == "back" then p.at.X else p.at.Z
	end

	-- how far the piece reaches from its middle along the wall and up (a turned piece by its circle)
	local function reach(p: ThemeInsideRules.Piece): (number, number)
		if p.round or math.abs(p.up.Y) < 0.99 then
			local r = math.max(p.size.Y, p.size.Z) / 2 * (if p.round then 1 else math.sqrt(2))
			return r, r
		end
		return p.size.Z / 2, p.size.Y / 2
	end

	describe("WallPatternRules (patternLooks, issue 2997)", function()
		for _, look in PatternLookRules.LOOKS do
			it(
				`lays {look.id} whole on the walls, sunk in the paper, clear of doors and the wainscot, never overlapping`,
				function()
					local pieces = WallPatternRules.pieces(look.id, INNERS, ROOM, { WAINSCOT })
					local perSide: { [string]: number } =
						{ front = 0, back = 0, left = 0, right = 0 }
					expect(#pieces > 20).to.equal(true)
					-- near the Bubble wallpaper's count, so a worn pattern stays light on phones
					expect(#pieces < 750).to.equal(true)
					for _, p in pieces do
						local side = sideOf(p)
						perSide[side] += 1
						local b = back(p)
						expect(b > 0 and b < ThemeInsideRules.SKIN).to.equal(true)
						local ra, ru = reach(p)
						local a = alongOf(p)
						-- not over the front door's gap (x 0.78 to 21.62, up from 3.3 to 9.5)
						if side == "front" then
							local over = a + ra > 0.79
								and a - ra < 21.61
								and p.at.Y + ru > 3.31
								and p.at.Y - ru < 9.49
							expect(over).to.equal(false)
						end
						-- not behind the wainscot
						if side == "right" then
							expect(p.at.Y - ru >= 3 - 0.06).to.equal(true)
						end
					end
					for _, side in { "front", "back", "left", "right" } do
						expect(perSide[side] > 0).to.equal(true)
					end
					-- no two pieces with their face on one plane overlap (that would flicker)
					for i = 1, #pieces do
						local p = pieces[i]
						for j = i + 1, #pieces do
							local q = pieces[j]
							if sideOf(p) == sideOf(q) and math.abs(p.size.X - q.size.X) < 1e-6 then
								local pa, pu = reach(p)
								local qa, qu = reach(q)
								local da = math.abs(alongOf(p) - alongOf(q))
								local du = math.abs(p.at.Y - q.at.Y)
								local apart
								if p.round and q.round then
									apart = math.sqrt(da * da + du * du) >= pa + qa - 1e-3
								else
									apart = da >= pa + qa - 1e-3 or du >= pu + qu - 1e-3
								end
								expect(apart).to.equal(true)
							end
						end
					end
				end
			)
		end

		it("keeps no stray plaid band bits: every band across crosses an upright band", function()
			local spec = WallPatternRules.PLAID
			local across = 0
			for _, p in WallPatternRules.pieces("PicnicPlaid", INNERS, ROOM, { WAINSCOT }) do
				if p.color == spec.across then
					across += 1
					expect(p.size.Z >= spec.band - 1e-6).to.equal(true)
				end
			end
			expect(across > 0).to.equal(true)
		end)

		it(
			"(paperBehind) runs every stripe full height at an even step behind decor that stands out",
			function()
				local spec = WallPatternRules.STRIPE
				-- a pilaster 0.1 out from the right wall and a flat sticker only 0.06 out (it would z-fight)
				local PILASTER = box(23.95, 9, 8.25, 0.1, 12, 0.5)
				local STICKER = box(23.97, 7, 5, 0.06, 2, 2)
				local blockers = { WAINSCOT, PILASTER, STICKER }
				local function rightStripes(
					behind: boolean
				): { [number]: { ThemeInsideRules.Piece } }
					local by: { [number]: { ThemeInsideRules.Piece } } = {}
					for _, p in
						WallPatternRules.pieces("CandyStripes", INNERS, ROOM, blockers, behind)
					do
						if sideOf(p) == "right" then
							local key = math.floor(alongOf(p) * 100 + 0.5)
							local list = by[key] or {}
							table.insert(list, p)
							by[key] = list
						end
					end
					return by
				end
				local before, after = 0, 0
				for _ in rightStripes(false) do
					before += 1
				end
				local keys: { number } = {}
				for key, list in rightStripes(true) do
					after += 1
					table.insert(keys, key)
					local low, high = math.huge, -math.huge
					for _, p in list do
						low = math.min(low, p.at.Y - p.size.Y / 2)
						high = math.max(high, p.at.Y + p.size.Y / 2)
						-- the flat sticker still cuts it
						local a = alongOf(p)
						local over = a + spec.width / 2 > 4
							and a - spec.width / 2 < 6
							and p.at.Y + p.size.Y / 2 > 6
							and p.at.Y - p.size.Y / 2 < 8
						expect(over).to.equal(false)
					end
					-- from the floor, behind the wainscot, to the top of the wall
					expect(low <= ROOM.min.Y + 1e-3).to.equal(true)
					expect(high >= ROOM.max.Y - WallPatternRules.CELL).to.equal(true)
				end
				-- the pilaster no longer takes a stripe away: one stripe every step along the whole wall
				expect(after > before).to.equal(true)
				table.sort(keys)
				for i = 2, #keys do
					expect(math.abs(keys[i] - keys[i - 1] - spec.step * 100) <= 1).to.equal(true)
				end
			end
		)

		it("has no pattern for other looks", function()
			expect(#WallPatternRules.pieces("Mint", INNERS, ROOM, {})).to.equal(0)
			expect(#WallPatternRules.pieces(nil, INNERS, ROOM, {})).to.equal(0)
			expect(WallPatternRules.has("PicnicPlaid")).to.equal(true)
			expect(WallPatternRules.has("BubbleWallpaper")).to.equal(false)
		end)
	end)
end
