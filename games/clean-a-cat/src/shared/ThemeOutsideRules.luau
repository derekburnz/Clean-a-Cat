--!strict
-- ThemeOutsideRules (switch outsideLooks, issue 2798; Derek 2026-12-10: "make sure cosmetics in game for spa like
-- wallpaper change the look outside too not just inside"). A wall look worn in the theme slot (PassWearRules: Mint,
-- Peach, Lilac, the Bubble wallpaper build, the Disco and Royal packs, the pattern looks) also dresses the spa's
-- outside:
--   * every outer wall takes the look's colour (`front`; issue 2824: the side and back walls had a soft tint of it,
--     `sides`, which read as walls left white; `sides` is now the inside colour of the dark looks only), as thin
--     skins on the shell's outer faces, so the inside walls stay as they are;
--   * the window trim and the strips (rails, cornice) take its accent (`accent`); the panels on the walls (the
--     wainscot band, corner posts, parapet) the walls' colour (issue 2824, `paint`).
--   * (roofLooks, issue 2998; page video reshoot: "roof colour changes along with the walls") the roof's panels and
--     ridge take a deeper shade of the walls' colour (`roof`), and its gable ends the walls' colour.
-- Looks that are things, not a finish (the Winter Bells decorations, the lit tree, the advent star), have no palette:
-- the outside stays as it is. Pure: boxes are in the plot's pivot frame, the front of the plot is -Z. Server
-- (server/Util/SpaOutside.luau, called by PassWearService).
local ThemeOutsideRules = {}

ThemeOutsideRules.FLAG = "outsideLooks"
ThemeOutsideRules.ROOF_FLAG = "roofLooks" -- (issue 2998)
-- (hotelLooks, issue 3619) the Cat Hotel annex behind the spa (HotelWing, HotelPlay, a lower building against the
-- walk-in spa's back wall since issue 3608) takes the look on its outside too: its own `_Wall`, `_Bands` and `_Roof`
-- models are dressed as the plot's are, in the hotel's own frame. Its inside stays as it is.
ThemeOutsideRules.ANNEX_FLAG = "hotelLooks"
ThemeOutsideRules.ROOF_SHADE = 0.82 -- the roof is the walls' colour times this: the same look, a step deeper
ThemeOutsideRules.SKINS = "PassThemeOutside" -- the skins' model, inside the theme model so they come and go with it
ThemeOutsideRules.SKIN = 0.04 -- a skin's thickness: thinner than any facade piece that sits on the wall
ThemeOutsideRules.NEAR = 0.6 -- a wall part's outer face this close to the shell's outer box is a shell wall
ThemeOutsideRules.SNAP = 1 -- a skin's end this close to a corner reaches round to the corner
ThemeOutsideRules.OUTSIDE = 0.25 -- a trim or band piece whose middle is past the shell face minus this is outside

ThemeOutsideRules.STRIP = 1 -- a band piece lower than this is a strip (rail, cornice, plinth edge): the accent
ThemeOutsideRules.NARROW = 0.3 -- and one narrower than this along its wall (a post between wainscot panels)
-- (issue 2824, Derek 2026-12-10: "the bottoms and some other places seem to not change with the rest of wall color")
-- Plot models flat on the outer walls that take the look: a panel (the wainscot, a corner post, the parapet) the wall's
-- own colour, a strip the accent. The window `_Trim` keeps the accent as before.
ThemeOutsideRules.PAINTED =
	table.freeze({ "_Bands", "_Facade_Decor", "_Show_Tier3_Outside_Decor" }) :: { string }

-- `roof`: the roof panels' own colour where a shade of the walls would not do (a butter yellow turns mustard)
export type Palette = { front: Color3, sides: Color3, accent: Color3, roof: Color3? }
export type Box = { min: Vector3, max: Vector3 }
export type Skin = { min: Vector3, max: Vector3, front: boolean }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Colours from each look's own model (the most used colour for `front`), on the style guide's soft pastels.
ThemeOutsideRules.PALETTES = table.freeze({
	Mint = table.freeze({
		front = rgb(168, 230, 207),
		sides = rgb(222, 245, 236),
		accent = rgb(255, 246, 236),
	}),
	Peach = table.freeze({
		front = rgb(246, 196, 156),
		sides = rgb(252, 228, 208),
		accent = rgb(255, 246, 236),
	}),
	Lilac = table.freeze({
		front = rgb(201, 184, 232),
		sides = rgb(232, 224, 246),
		accent = rgb(148, 121, 190),
	}),
	BubbleWallpaper = table.freeze({
		front = rgb(194, 227, 244),
		sides = rgb(226, 242, 250),
		accent = rgb(255, 179, 199),
	}),
	-- (patternLooks, issue 2997) the pattern looks: the walls a deeper shade of the inside paper, so the spa reads
	-- from the street, and an accent from the pattern
	CandyStripes = table.freeze({
		front = rgb(255, 196, 214),
		sides = rgb(255, 228, 236),
		accent = rgb(255, 249, 242),
	}),
	PicnicPlaid = table.freeze({
		front = rgb(178, 222, 200),
		sides = rgb(224, 243, 233),
		accent = rgb(255, 249, 242),
	}),
	Diamonds = table.freeze({
		front = rgb(214, 200, 240),
		sides = rgb(236, 230, 250),
		accent = rgb(255, 214, 140),
	}),
	PawPrints = table.freeze({
		front = rgb(246, 214, 178),
		sides = rgb(252, 236, 216),
		accent = rgb(232, 118, 152),
	}),
	-- (moreWalls, issue 5199) the walls in each paper's own colour, white trim
	Hearts = table.freeze({
		front = rgb(255, 170, 190),
		sides = rgb(255, 224, 232),
		accent = rgb(255, 249, 242),
	}),
	Clouds = table.freeze({
		front = rgb(134, 200, 246),
		sides = rgb(222, 240, 253),
		accent = rgb(255, 249, 242),
	}),
	Daisies = table.freeze({
		front = rgb(255, 206, 110),
		sides = rgb(255, 244, 214),
		accent = rgb(255, 249, 242),
	}),
	Checkers = table.freeze({
		front = rgb(176, 146, 226),
		sides = rgb(236, 228, 250),
		accent = rgb(255, 249, 242),
	}),
	Fish = table.freeze({
		front = rgb(98, 206, 200),
		sides = rgb(214, 244, 242),
		accent = rgb(255, 249, 242),
	}),
	RainbowStripes = table.freeze({
		front = rgb(255, 166, 140),
		sides = rgb(255, 228, 218),
		accent = rgb(255, 249, 242),
	}),
	Disco = table.freeze({
		front = rgb(31, 42, 68),
		sides = rgb(62, 74, 104),
		accent = rgb(255, 107, 129),
	}),
	Royal = table.freeze({
		front = rgb(142, 42, 74),
		sides = rgb(222, 178, 192),
		accent = rgb(242, 193, 78),
	}),
	-- CatPass season 2 (issue 4769): white trim, no gold (issue 4862). Honey, the pick of five in Studio (issue 4952):
	-- the walls stand in blue shade most of the day, where the pictures' butter (250, 226, 140) read olive
	Moonbeam = table.freeze({
		front = rgb(255, 206, 110),
		sides = rgb(255, 245, 210),
		accent = rgb(255, 249, 242),
		roof = rgb(143, 211, 254),
	} :: Palette),
	Rainbow = table.freeze({
		front = rgb(150, 212, 246),
		sides = rgb(222, 241, 252),
		accent = rgb(255, 249, 242),
	}),
	StarryNight = table.freeze({
		front = rgb(150, 140, 220),
		sides = rgb(220, 215, 245),
		accent = rgb(255, 249, 242),
	}),
}) :: { [string]: Palette }

-- (roofLooks, issue 2998) The roof panels' colour for `palette`: its walls' colour a step deeper, so the roof still
-- reads as a roof over walls of the same look. A look with a roof colour of its own keeps that.
function ThemeOutsideRules.roof(palette: Palette): Color3
	if palette.roof then
		return palette.roof
	end
	local c = palette.front
	local k = ThemeOutsideRules.ROOF_SHADE
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

-- (frontLooks, issue 3033; Derek 2026-12-13: "show the sign outside (style changing also) ... and the decorations for
-- that changing also") The front's decorations follow the worn wall look too: the awnings' coloured stripes (their
-- cream stripes stay) and the flower pots by the door take the look's stripe colour (`front`), a shade that stands
-- out against its walls. The pieces are found by their model's name ending and their own colour (FRONT_PIECES), so
-- a pot's soil or a bush's leaves never change. The sign's skin is PatternLookRules.FRONT_SIGNS.
ThemeOutsideRules.FRONT_FLAG = "frontLooks"
ThemeOutsideRules.FRONT_PIECES = table.freeze({
	{ tail = "_Outside_Canopy", color = Color3.fromRGB(168, 230, 207) }, -- the awnings' mint stripes and ends
	{ tail = "_Outside_Decor", color = Color3.fromRGB(196, 122, 88) }, -- the terracotta pots
}) :: { { tail: string, color: Color3 } }
ThemeOutsideRules.FRONT_STRIPES = table.freeze({
	Mint = rgb(118, 196, 168),
	Peach = rgb(232, 118, 152),
	Lilac = rgb(148, 121, 190),
	BubbleWallpaper = rgb(255, 179, 199),
	CandyStripes = rgb(255, 150, 180),
	PicnicPlaid = rgb(96, 186, 150),
	Diamonds = rgb(186, 164, 228),
	PawPrints = rgb(232, 118, 152),
	Hearts = rgb(232, 72, 108),
	Clouds = rgb(94, 160, 226),
	Daisies = rgb(120, 190, 120),
	Checkers = rgb(150, 112, 214),
	Fish = rgb(255, 138, 92),
	RainbowStripes = rgb(94, 176, 240),
	Disco = rgb(255, 107, 129),
	Royal = rgb(242, 193, 78),
	Moonbeam = rgb(143, 211, 254),
	Rainbow = rgb(255, 150, 180),
	StarryNight = rgb(142, 124, 240),
}) :: { [string]: Color3 }

-- (frontLooks) The stripe colour of the worn look `item`, or nil.
function ThemeOutsideRules.stripe(item: string?): Color3?
	if type(item) ~= "string" then
		return nil
	end
	local found: Color3? = ThemeOutsideRules.FRONT_STRIPES[item]
	return found
end

-- (frontLooks) Whether a part of colour `color` in a plot model named `name` is a front piece that takes the stripe.
function ThemeOutsideRules.isFrontPiece(name: string, color: Color3): boolean
	for _, piece in ThemeOutsideRules.FRONT_PIECES do
		local c = piece.color
		if
			string.sub(name, -#piece.tail) == piece.tail
			and math.abs(color.R - c.R) < 0.01
			and math.abs(color.G - c.G) < 0.01
			and math.abs(color.B - c.B) < 0.01
		then
			return true
		end
	end
	return false
end

-- The outside colours of the worn theme `item`, or nil when it has none (or nothing is worn).
function ThemeOutsideRules.palette(item: string?): Palette?
	if type(item) ~= "string" then
		return nil
	end
	local found: Palette? = ThemeOutsideRules.PALETTES[item]
	return found
end

-- The box round every box in `boxes` (the shell walls' outer box), or nil for none.
function ThemeOutsideRules.shell(boxes: { Box }): Box?
	local first = boxes[1]
	if first == nil then
		return nil
	end
	local low: Vector3 = first.min
	local high: Vector3 = first.max
	for _, box in boxes do
		low = Vector3.new(
			math.min(low.X, box.min.X),
			math.min(low.Y, box.min.Y),
			math.min(low.Z, box.min.Z)
		)
		high = Vector3.new(
			math.max(high.X, box.max.X),
			math.max(high.Y, box.max.Y),
			math.max(high.Z, box.max.Z)
		)
	end
	return { min = low, max = high }
end

-- The skin for the wall part `box` inside `shell`, or nil when it is not a shell wall (an inside wall, or one thick
-- along both ground axes). The skin lies SKIN thick on its outer face. Front and back skins whose ends come near a
-- corner reach round it a little past the side skins, which stop just inside them, so the corner shows one colour
-- and no two faces share a plane.
function ThemeOutsideRules.skin(box: Box, shell: Box): Skin?
	local size = box.max - box.min
	local skin = ThemeOutsideRules.SKIN
	local alongX = size.X <= size.Z -- the wall is thin along X: a side wall, facing +X or -X
	local thin = if alongX then size.X else size.Z
	if thin > 2 then
		return nil
	end
	local low = box.min
	local high = box.max
	if alongX then
		local toHigh = shell.max.X - high.X
		local toLow = low.X - shell.min.X
		local zLow = if low.Z - shell.min.Z <= ThemeOutsideRules.SNAP
			then shell.min.Z - (skin - 0.01)
			else low.Z
		local zHigh = if shell.max.Z - high.Z <= ThemeOutsideRules.SNAP
			then shell.max.Z + (skin - 0.01)
			else high.Z
		if toHigh <= toLow and toHigh <= ThemeOutsideRules.NEAR then
			return {
				min = Vector3.new(high.X, low.Y, zLow),
				max = Vector3.new(high.X + skin, high.Y, zHigh),
				front = false,
			}
		elseif toLow < toHigh and toLow <= ThemeOutsideRules.NEAR then
			return {
				min = Vector3.new(low.X - skin, low.Y, zLow),
				max = Vector3.new(low.X, high.Y, zHigh),
				front = false,
			}
		end
		return nil
	end
	local toHigh = shell.max.Z - high.Z
	local toLow = low.Z - shell.min.Z
	local xLow = if low.X - shell.min.X <= ThemeOutsideRules.SNAP
		then shell.min.X - (skin + 0.01)
		else low.X
	local xHigh = if shell.max.X - high.X <= ThemeOutsideRules.SNAP
		then shell.max.X + (skin + 0.01)
		else high.X
	if toLow <= toHigh and toLow <= ThemeOutsideRules.NEAR then
		return {
			min = Vector3.new(xLow, low.Y, low.Z - skin),
			max = Vector3.new(xHigh, high.Y, low.Z),
			front = true, -- the plot's front is -Z
		}
	elseif toHigh < toLow and toHigh <= ThemeOutsideRules.NEAR then
		return {
			min = Vector3.new(xLow, low.Y, high.Z),
			max = Vector3.new(xHigh, high.Y, high.Z + skin),
			front = false,
		}
	end
	return nil
end

-- Is the trim or band piece with middle `middle` on the outside of `shell` (not the wainscot inside)?
function ThemeOutsideRules.outside(middle: Vector3, shell: Box): boolean
	local edge = ThemeOutsideRules.OUTSIDE
	return middle.X > shell.max.X - edge
		or middle.X < shell.min.X + edge
		or middle.Z > shell.max.Z - edge
		or middle.Z < shell.min.Z + edge
end

-- (issue 2824) Whether a piece `high` tall and `along` wide along its wall is a strip (a rail, cornice or the thin
-- post between two wainscot panels), which takes the trim colour, rather than a panel, which takes the wall's.
function ThemeOutsideRules.isStrip(high: number, along: number): boolean
	return high < ThemeOutsideRules.STRIP or along < ThemeOutsideRules.NARROW
end

-- (issue 2824) The colour of the worn `palette` that the outside piece `box` (in the plot's frame) takes, or nil when
-- it is not on the outside of `shell`: a strip (isStrip) the accent, a panel the walls' colour.
function ThemeOutsideRules.paint(box: Box, shell: Box, palette: Palette): Color3?
	local middle = (box.min + box.max) / 2
	if not ThemeOutsideRules.outside(middle, shell) then
		return nil
	end
	-- the wall it is on, for its width along that wall
	local toFront = middle.Z - shell.min.Z
	local toBack = shell.max.Z - middle.Z
	local toSide = math.min(shell.max.X - middle.X, middle.X - shell.min.X)
	local along = if toSide < math.min(toFront, toBack)
		then box.max.Z - box.min.Z
		else box.max.X - box.min.X
	if ThemeOutsideRules.isStrip(box.max.Y - box.min.Y, along) then
		return palette.accent
	end
	return palette.front -- every wall one colour, as the skins
end

return ThemeOutsideRules
