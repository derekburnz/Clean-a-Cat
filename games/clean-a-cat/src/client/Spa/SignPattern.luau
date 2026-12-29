--!strict
-- SignPattern: the sign skin of a spa wearing a pattern look or the Bubble wallpaper (switch patternLooks, issue 2997;
-- PatternLookRules.SIGNS). Drawn on that spa's name sign face (the SurfaceGui SpaSignController makes): the look's
-- pattern fills the face, and a cream name plate with a navy edge sits over its middle, so the pattern shows as a rim
-- round the name and the words read exactly as on a plain sign. Behind everything else on the face (ZIndex under 1).
-- Pieces fully under the plate are not made, and the turned diamonds are kept whole inside the face, since a turned
-- frame is not clipped by its parent. Client only, from the owner's Player attribute PatternLookRules.SIGN_ATTRIBUTE.
--
--   SignPattern.draw(gui, key)   puts look `key`'s skin on the face, or takes it off for nil
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PatternLookRules = require(Shared:WaitForChild("PatternLookRules"))

local SignPattern = {}

local NAME = "PatternSkin" -- the pattern frame on the face
local PLATE = "PatternPlate"
local KEY = "SignPatternKey" -- on the gui: the key drawn now
local RIM = 16 -- px of pattern round the plate (the face is 330 by 114 px)
local CREAM = Color3.fromHex("FFF9F2")
local INK = Color3.fromHex("2F3E5C") -- the sign's own navy

local function frame(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3
): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = -2
	f.Parent = parent
	return f
end

local function round(f: Frame)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
end

-- Whether the box x, y, w, h is all under the plate (so it would never show).
local function underPlate(
	width: number,
	height: number,
	x: number,
	y: number,
	w: number,
	h: number
): boolean
	return x >= RIM and y >= RIM and x + w <= width - RIM and y + h <= height - RIM
end

local function dot(holder: Frame, cx: number, cy: number, size: number, color: Color3)
	round(frame(holder, cx - size / 2, cy - size / 2, size, size, color))
end

-- (moreWalls, issue 5199) The small pictures of the walls (WallPatternRules.MOTIFS), at rim size: at most 14 px high.
type Draw = (holder: Frame, cx: number, cy: number, sign: PatternLookRules.Sign, n: number) -> ()
local DRAWN: { [string]: Draw } = {
	hearts = function(holder, cx, cy, sign, n)
		local ink = if n % 2 == 0 then sign.ink2 else sign.ink
		frame(holder, cx - 3.5, cy - 2.5, 7, 7, ink).Rotation = 45
		dot(holder, cx - 2.5, cy - 1.5, 7, ink)
		dot(holder, cx + 2.5, cy - 1.5, 7, ink)
	end,
	clouds = function(holder, cx, cy, sign)
		frame(holder, cx - 5, cy - 1, 10, 6, sign.ink)
		dot(holder, cx - 5, cy + 2, 6, sign.ink)
		dot(holder, cx + 5, cy + 1.5, 7, sign.ink)
		dot(holder, cx, cy - 1, 10, sign.ink)
	end,
	daisies = function(holder, cx, cy, sign)
		for k = 0, 4 do
			local a = math.rad(72 * k)
			dot(holder, cx + math.sin(a) * 4, cy - math.cos(a) * 4, 5, sign.ink)
		end
		dot(holder, cx, cy, 5, sign.ink2)
	end,
	fish = function(holder, cx, cy, sign, n)
		local ink = if n % 2 == 0 then sign.ink2 else sign.ink
		frame(holder, cx - 7, cy - 3, 6, 6, ink).Rotation = 45
		dot(holder, cx + 2, cy, 10, ink)
		dot(holder, cx + 4, cy - 1, 2, INK)
	end,
}

local function fill(holder: Frame, sign: PatternLookRules.Sign, width: number, height: number)
	local kind = sign.kind
	if kind == "stripes" then
		local x = 4
		while x < width do
			frame(holder, x, 0, 10, height, sign.ink)
			x += 24
		end
	elseif kind == "plaid" then
		local y = 4
		while y < height do
			frame(holder, 0, y, width, 8, sign.ink)
			y += 22
		end
		local x = 4
		while x < width do
			frame(holder, x, 0, 8, height, sign.ink2)
			x += 22
		end
	elseif kind == "diamonds" then
		local side = 9
		local reach = side * math.sqrt(2) / 2
		local row = 0
		local cy = RIM / 2
		while cy < height do
			local cx = RIM / 2 + (if row % 2 == 1 then 11 else 0)
			local n = 0
			while cx < width do
				local inside = cx - reach >= 0
					and cx + reach <= width
					and cy - reach >= 0
					and cy + reach <= height
				if
					inside
					and not underPlate(width, height, cx - reach, cy - reach, 2 * reach, 2 * reach)
				then
					local d = frame(
						holder,
						cx - side / 2,
						cy - side / 2,
						side,
						side,
						if (n + row) % 2 == 0 then sign.ink else sign.ink2
					)
					d.Rotation = 45
				end
				n += 1
				cx += 22
			end
			row += 1
			cy += 11
		end
	elseif kind == "paws" then
		-- a pad and four toes, along the rim
		local function paw(cx: number, cy: number)
			local pad = frame(holder, cx - 4, cy - 2, 8, 8, sign.ink)
			round(pad)
			for _, toe in { { -5, -5 }, { -2, -8 }, { 2, -8 }, { 5, -5 } } do
				local t = frame(holder, cx + toe[1] - 1.5, cy + toe[2] - 1.5 + 2, 3, 3, sign.ink)
				round(t)
			end
		end
		local x = 14
		while x < width - 8 do
			paw(x, 8)
			paw(x + 11, height - 8)
			x += 24
		end
		local y = 30
		while y < height - 24 do
			paw(8, y)
			paw(width - 8, y)
			y += 24
		end
	elseif kind == "rainbow" then
		-- (moreWalls, issue 5199) the stripes of the walls, in the same turn
		local colors = PatternLookRules.RAINBOW
		local n = 0
		local x = 4
		while x < width do
			frame(holder, x, 0, 12, height, colors[n % #colors + 1])
			n += 1
			x += 17
		end
	elseif kind == "checks" then
		local side = RIM / 2
		local row = 0
		while row * side < height do
			local column = row % 2
			while column * side < width do
				local cx, cy = column * side, row * side
				if not underPlate(width, height, cx, cy, side, side) then
					frame(holder, cx, cy, side, side, sign.ink)
				end
				column += 2
			end
			row += 1
		end
	elseif DRAWN[kind] then
		-- (moreWalls) one small picture after the other along the rim, never cut by the face's edge
		local draw = DRAWN[kind]
		local n = 0
		local function put(cx: number, cy: number)
			n += 1
			draw(holder, cx, cy, sign, n)
		end
		local x = 12
		while x < width - 9 do
			put(x, RIM / 2)
			put(x, height - RIM / 2)
			x += 20
		end
		local y = 28
		while y < height - 22 do
			put(RIM / 2, y)
			put(width - RIM / 2, y)
			y += 18
		end
	elseif kind == "dots" then
		-- (frontLooks, issue 3033) marquee dots round the rim, every third one the second colour
		local n = 0
		local function dot(cx: number, cy: number)
			n += 1
			local d =
				frame(holder, cx - 4, cy - 4, 8, 8, if n % 3 == 0 then sign.ink2 else sign.ink)
			round(d)
		end
		local x = 10
		while x < width - 6 do
			dot(x, RIM / 2)
			dot(x, height - RIM / 2)
			x += 16
		end
		local y = 26
		while y < height - 20 do
			dot(RIM / 2, y)
			dot(width - RIM / 2, y)
			y += 16
		end
	elseif kind == "bubbles" then
		local sizes = { 12, 8, 10, 6, 11, 7 }
		local n = 0
		local function bubble(cx: number, cy: number)
			n += 1
			local size = sizes[n % #sizes + 1]
			local b = frame(
				holder,
				cx - size / 2,
				cy - size / 2,
				size,
				size,
				if n % 3 == 0 then sign.ink2 else sign.ink
			)
			round(b)
		end
		local x = 10
		while x < width - 6 do
			bubble(x, 8)
			bubble(x + 9, height - 8)
			x += 18
		end
		local y = 28
		while y < height - 20 do
			bubble(8, y)
			bubble(width - 8, y)
			y += 18
		end
	end
end

function SignPattern.draw(gui: SurfaceGui, key: string?)
	local sign = PatternLookRules.anySign(key, true) -- (frontLooks) the server sets a solid look's key only with it on
	local want: string? = if sign then key else nil
	if gui:GetAttribute(KEY) == want and (want == nil or gui:FindFirstChild(NAME) ~= nil) then
		return -- drawn already
	end
	for _, name in { NAME, PLATE } do
		local old = gui:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	gui:SetAttribute(KEY, want)
	if sign == nil then
		return
	end
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local size = gui.AbsoluteSize
	local width = if size.X > 0 then size.X else 330
	local height = if size.Y > 0 then size.Y else 114
	local holder = Instance.new("Frame")
	holder.Name = NAME
	holder.BorderSizePixel = 0
	holder.BackgroundColor3 = sign.paper
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	holder.ZIndex = -3
	holder.Parent = gui
	fill(holder, sign, width, height)
	local plate = Instance.new("Frame")
	plate.Name = PLATE
	plate.BorderSizePixel = 0
	plate.BackgroundColor3 = CREAM
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Position = UDim2.fromScale(0.5, 0.5)
	plate.Size = UDim2.new(1, -2 * RIM, 1, -2 * RIM)
	plate.ZIndex = -1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = plate
	local edge = Instance.new("UIStroke")
	edge.Thickness = 2
	edge.Color = INK
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = plate
	plate.Parent = gui
end

return SignPattern
