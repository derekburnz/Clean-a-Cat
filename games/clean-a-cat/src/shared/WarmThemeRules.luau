--!strict
-- WarmThemeRules: the colour map of the switch warmTheme (issue 2543, Derek 2026-12-09: "I don't like the purple
-- design that we keep reusing for a lot of the menus ... It's just very clashy, the pure purple. Don't use that
-- design."). Pure, so the spec can check every colour and its contrast. UI/WarmTheme applies it to every window.
--
-- A colour is "purple" when its hue is between 245 and 295 degrees and it has some colour in it (HSV saturation at
-- least 0.05); anything else (cream, white, pink, gold, green, red, blue, grey) comes back unchanged. The two rarity
-- colours that are purple on purpose (Epic, and Special without specialRuby: Kit.RARITY) are passed in as `keep` and stay as they are, so a
-- cat's rarity still reads the same everywhere.
--
-- Purple becomes the white and soft pink look:
--   ink    (text, text outlines, card edges)  a warm dark berry brown at hue 350, as dark as the purple was, so text
--          keeps its contrast (the old ink 45226B becomes 662E37: 10.4 to 1 on white, 7.8 to 1 on the window body)
--   fill   (backgrounds, gradients, tints)
--          pale lilac (value 0.85 and up)  a pale cream blush at hue 345 (the window body DCC8F2 becomes F7E4E9)
--          dim purple (value under 0.3)     a dim warm brown at hue 350 (the dark backdrop behind a window)
--          any other purple                 a raspberry pink at hue 340, a little lighter (the Play gifts panel)
--
--   WarmThemeRules.isPurple(c)            true when the map changes c
--   WarmThemeRules.ink(c, keep?)          the colour text or an outline in colour c shows
--   WarmThemeRules.fill(c, keep?, greys?) the colour a background in colour c shows
--   WarmThemeRules.dim(c)                 the colour a full-screen dim in colour c shows: a plain soft charcoal, no
--                                         purple and no pink tint over the world (Derek 2026-12-09 on the pet
--                                         reveal: "I don't like the purplish background when pulling a cat")
--   WarmThemeRules.isTintOf(c, bases)     true when c is one of bases lightened toward white (epicLilac)
--   WarmThemeRules.contrast(a, b)         the WCAG contrast ratio of two colours (1 to 21)
local WarmThemeRules = {}

WarmThemeRules.HUE_FROM = 245 / 360
WarmThemeRules.HUE_TO = 295 / 360
WarmThemeRules.MIN_SATURATION = 0.05
WarmThemeRules.INK_HUE = 350 / 360
WarmThemeRules.PALE_HUE = 345 / 360
WarmThemeRules.PANEL_HUE = 340 / 360

local function hsv(c: Color3): (number, number, number)
	local r, g, b = c.R, c.G, c.B
	local high = math.max(r, g, b)
	local low = math.min(r, g, b)
	local span = high - low
	local h = 0
	if span > 0 then
		if high == r then
			h = ((g - b) / span) % 6
		elseif high == g then
			h = (b - r) / span + 2
		else
			h = (r - g) / span + 4
		end
		h /= 6
	end
	local s = if high > 0 then span / high else 0
	return h, s, high
end

local function near(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) < 0.004
		and math.abs(a.G - b.G) < 0.004
		and math.abs(a.B - b.B) < 0.004
end

local function kept(c: Color3, keep: { Color3 }?): boolean
	if keep then
		for _, k in keep do
			if near(c, k) then
				return true
			end
		end
	end
	return false
end

-- (switch epicLilac, issue 3583 and its follow-up) True when `c` is one of `bases` lightened toward white by any amount
-- (the base itself, a pale chip, a portrait circle): each screen tints its Epic colour its own way, so the warm theme
-- keeps every such tint lilac, not only the exact rarity colour. A window purple (the body DCC8F2, the ink 45226B) is
-- not on that line and is still mapped.
WarmThemeRules.TINT_NEAR = 0.006

function WarmThemeRules.isTintOf(c: Color3, bases: { Color3 }): boolean
	for _, base in bases do
		local room = 1 - base.G -- green is the lowest channel of a purple: the most room toward white
		if room > 0.05 then
			local t = (c.G - base.G) / room
			if t >= -0.01 and t <= 0.97 then
				local want = base:Lerp(Color3.new(1, 1, 1), math.clamp(t, 0, 1))
				if
					math.abs(c.R - want.R) < WarmThemeRules.TINT_NEAR
					and math.abs(c.G - want.G) < WarmThemeRules.TINT_NEAR
					and math.abs(c.B - want.B) < WarmThemeRules.TINT_NEAR
				then
					return true
				end
			end
		end
	end
	return false
end

function WarmThemeRules.isPurple(c: Color3): boolean
	local h, s = hsv(c)
	return h >= WarmThemeRules.HUE_FROM
		and h <= WarmThemeRules.HUE_TO
		and s >= WarmThemeRules.MIN_SATURATION
end

function WarmThemeRules.ink(c: Color3, keep: { Color3 }?): Color3
	if not WarmThemeRules.isPurple(c) or kept(c, keep) then
		return c
	end
	local _, s, v = hsv(c)
	return Color3.fromHSV(WarmThemeRules.INK_HUE, math.min(0.55, s * 0.8), v * 0.95)
end

-- (switch warmGreys, issue 3439) A lilac grey (little colour in it, not the pale window body) is a locked, busy or
-- taken look: it becomes a plain grey of the same lightness, not the raspberry pink the map gives a mid purple.
WarmThemeRules.GREY_SATURATION = 0.12
WarmThemeRules.GREY_VALUE = 0.95

function WarmThemeRules.fill(c: Color3, keep: { Color3 }?, greys: boolean?): Color3
	if not WarmThemeRules.isPurple(c) or kept(c, keep) then
		return c
	end
	local _, s, v = hsv(c)
	if greys == true and s < WarmThemeRules.GREY_SATURATION and v < WarmThemeRules.GREY_VALUE then
		return Color3.fromHSV(0, 0, v)
	end
	if v >= 0.85 then
		return Color3.fromHSV(WarmThemeRules.PALE_HUE, math.min(s * 0.45, 0.16), math.max(v, 0.97))
	elseif v < 0.3 then
		return Color3.fromHSV(WarmThemeRules.INK_HUE, math.min(0.5, s), v)
	end
	return Color3.fromHSV(WarmThemeRules.PANEL_HUE, math.max(s, 0.55), math.min(0.8, v * 1.2))
end

WarmThemeRules.DIM = Color3.fromHex("1E1A1C")

function WarmThemeRules.dim(c: Color3): Color3
	return if WarmThemeRules.isPurple(c) then WarmThemeRules.DIM else c
end

local function channel(x: number): number
	return if x <= 0.03928 then x / 12.92 else ((x + 0.055) / 1.055) ^ 2.4
end

local function luminance(c: Color3): number
	return 0.2126 * channel(c.R) + 0.7152 * channel(c.G) + 0.0722 * channel(c.B)
end

function WarmThemeRules.contrast(a: Color3, b: Color3): number
	local la, lb = luminance(a), luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

return WarmThemeRules
