--!strict
-- BubbleVeil: the cover over the way into and out of the wash view as soap bubbles (switch bubbleVeil, issue 4179).
-- Derek, 2026-12-23: "fix the animation quick screen when starting cat wash minigame not just the plain blue screen
-- for a second". The plain blue screen is Effects/WashGlide's veil (switch washGlide): one full screen Frame in soap
-- blue that fades in, holds while the wash room is made ready and fades out.
--
-- With the switch on, WashGlide.veil hands over to play here, with the same contract and the same clock, so nothing
-- is slower and the camera's glide is untouched:
--   * the rise: pastel soap bubbles (soap blue, pink, cream, each with a white rim and a shine) swell up over the
--     screen from the bottom row to the top, like foam filling a tub. Every bubble is full at `at` seconds, the
--     moment the plain veil was full; the rise starts RISE seconds before it at most (the plain veil's rise is
--     WashGlide.VEIL_IN, so the first bubbles show a few frames sooner, the full cover not a frame later);
--   * the hold: while the room is made ready (WashGlide.MAX_WAIT at most, most often one frame) the bubbles bob a
--     little, each on its own beat, so the cover is never a still flat screen;
--   * the fall: the bubbles pop away from the bottom row up over WashGlide.VEIL_OUT, the plain veil's own fall.
-- A soft fill of the same soap blue sits behind the bubbles while they cover, so the swap under them can never show
-- through a gap between two bubbles.
--
-- Reduced Motion (UI/Comfort): no swell, no bob, no pop. The same still picture of bubbles fades in and out on the
-- plain veil's own times.
--
-- 24 round Frames, each with one UIStroke, one UIGradient and one shine Frame; no images, no particles, no sound.
-- Made when a veil starts and destroyed when it ends; with the switch off this module is never required.
--
--   BubbleVeil.layout(width, height) -> { Bubble }   pure: every bubble's middle and width in pixels, its row
--                                                    (1 at the top) and its colour's place in COLOURS
--   BubbleVeil.covers(bubbles, x, y, scale?) -> boolean   pure: is the pixel inside a bubble (each drawn at `scale`)
--   BubbleVeil.window(at) -> number                  pure: seconds the rise takes for a veil full at `at`
--   BubbleVeil.rise(t, at, row) -> number            pure: a bubble's size (0 to OVER, 1 = full) in `row`, `t`
--                                                    seconds into a veil that is full at `at`
--   BubbleVeil.bob(t, index) -> number               pure: the size of bubble `index`, `t` seconds into the hold
--   BubbleVeil.pop(t, row, seconds) -> number        pure: the size (1 to 0) `t` seconds into a fall of `seconds`
--   BubbleVeil.play(at, ready, onCovered, wait, out) plays it: full at `at`, holds until ready() (`wait` seconds
--                                                    at most), calls onCovered once, holds one frame, falls over
--                                                    `out` seconds
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BubbleVeil = {}

export type Bubble = { x: number, y: number, width: number, row: number, tint: number }

BubbleVeil.FLAG = "bubbleVeil"
BubbleVeil.GUI = "CleanACat_Fx_BubbleVeil"
BubbleVeil.COLUMNS = 6
BubbleVeil.ROWS = 4
BubbleVeil.RISE = 0.2 -- seconds the rise takes at most (a veil full sooner than this rises in the time it has)
BubbleVeil.SWELL = 0.6 -- share of the rise (and of the fall) one bubble takes; the rows' starts spread over the rest
BubbleVeil.OVER = 1.08 -- a small bubbly overshoot at the top of the swell
BubbleVeil.WIDE = 1.8 -- a bubble's width, in cells' longer sides, before its own SIZES factor: wide enough that the
-- smallest one in a corner still reaches the corner at the low point of its bob, on any screen shape
BubbleVeil.SIZES = { 0.94, 1.02, 1.1, 0.98, 1.06 } :: { number } -- no two neighbours the same size
BubbleVeil.BOB = 0.03 -- share of its size a bubble swells and shrinks by in the hold
BubbleVeil.BOB_SECONDS = 0.7 -- one bob
BubbleVeil.COLOURS = {
	Color3.fromHex("BFEFFF"), -- soap blue
	Color3.fromHex("FFD6EA"), -- pink
	Color3.fromHex("FFF6EC"), -- cream
} :: { Color3 }
BubbleVeil.FILL = Color3.fromHex("DDF5FF") -- the plain veil's own colour (Effects/WashGlide.COLOR)
BubbleVeil.RIM = 0.35 -- the white rim's transparency
BubbleVeil.SHINE = 0.3 -- the shine's transparency

function BubbleVeil.layout(width: number, height: number): { Bubble }
	local cols, rows = BubbleVeil.COLUMNS, BubbleVeil.ROWS
	local cell = math.max(width / cols, height / rows)
	local bubbles: { Bubble } = {}
	for row = 1, rows do
		for column = 1, cols do
			-- every other column sits an eighth of a cell lower and the rest an eighth higher, for a bubbly edge and
			-- no straight seams
			table.insert(bubbles, {
				x = (column - 0.5) / cols * width,
				y = (row - 0.5 + (column % 2 - 0.5) * 0.25) / rows * height,
				width = BubbleVeil.WIDE
					* cell
					* BubbleVeil.SIZES[(row * 2 + column * 3) % #BubbleVeil.SIZES + 1],
				row = row,
				tint = (row + column) % #BubbleVeil.COLOURS + 1,
			})
		end
	end
	return bubbles
end

function BubbleVeil.covers(bubbles: { Bubble }, x: number, y: number, scale: number?): boolean
	local k = scale or 1
	for _, bubble in bubbles do
		local reach = bubble.width * k / 2
		local dx, dy = x - bubble.x, y - bubble.y
		if dx * dx + dy * dy <= reach * reach then
			return true
		end
	end
	return false
end

function BubbleVeil.window(at: number): number
	return math.clamp(at, 1e-3, BubbleVeil.RISE)
end

-- 0 to 1 share of the way from the bottom row (first) to the top row (last)
local function turnOf(row: number): number
	return (BubbleVeil.ROWS - row) / math.max(BubbleVeil.ROWS - 1, 1)
end

-- 0 to 1 over a swell, rising past 1 to OVER and settling back to 1
local function swell(k: number): number
	if k <= 0 then
		return 0
	end
	if k >= 1 then
		return 1
	end
	if k < 0.7 then
		local u = k / 0.7
		return BubbleVeil.OVER * (1 - (1 - u) * (1 - u))
	end
	return BubbleVeil.OVER + (1 - BubbleVeil.OVER) * (k - 0.7) / 0.3
end

function BubbleVeil.rise(t: number, at: number, row: number): number
	if t >= at then
		return 1 -- full on the dot, whatever the rounding of the row's own start
	end
	local window = BubbleVeil.window(at)
	local grow = window * BubbleVeil.SWELL
	local start = at - window + turnOf(row) * (window - grow)
	return swell((t - start) / grow)
end

function BubbleVeil.bob(t: number, index: number): number
	return 1 + BubbleVeil.BOB * math.sin((t / BubbleVeil.BOB_SECONDS + index * 0.37) * 2 * math.pi)
end

function BubbleVeil.pop(t: number, row: number, seconds: number): number
	local length = math.max(seconds, 1e-3)
	local shrink = length * BubbleVeil.SWELL
	local k = math.clamp((t - turnOf(row) * (length - shrink)) / shrink, 0, 1)
	return 1 - k * k
end

local function reducedMotion(): boolean
	local ok, on = pcall(function()
		local Comfort =
			require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Comfort")) :: any
		return Comfort.reducedMotion()
	end)
	return ok and on == true
end

type Piece = { bubble: Bubble, frame: Frame, rim: UIStroke, shine: Frame }

local function makeGui(): (ScreenGui, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = BubbleVeil.GUI
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None -- under the notch too, as the plain veil (issue 2275)
	gui.DisplayOrder = 100 -- over every window and the wash interface
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local fill = Instance.new("Frame")
	fill.Name = "Veil"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = BubbleVeil.FILL
	fill.BackgroundTransparency = 1
	fill.Size = UDim2.fromScale(1, 1)
	fill.ZIndex = 1
	fill.Active = true -- swallows taps while it shows
	fill.Parent = gui
	return gui, fill
end

local function makeBubbles(gui: ScreenGui): { Piece }
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		local camera = workspace.CurrentCamera
		size = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	end
	local pieces: { Piece } = {}
	for _, bubble in BubbleVeil.layout(size.X, size.Y) do
		local frame = Instance.new("Frame")
		frame.Name = "Bubble"
		frame.BorderSizePixel = 0
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromScale(bubble.x / size.X, bubble.y / size.Y)
		frame.Size = UDim2.fromOffset(0, 0)
		frame.BackgroundColor3 = BubbleVeil.COLOURS[bubble.tint]
		frame.ZIndex = 2
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = frame
		-- a little darker toward the bottom right, so each bubble reads as round and not as a flat disc
		local shade = Instance.new("UIGradient")
		shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(226, 234, 246))
		shade.Rotation = 55
		shade.Parent = frame
		local rim = Instance.new("UIStroke")
		rim.Color = Color3.new(1, 1, 1)
		rim.Thickness = math.max(2, math.floor(bubble.width / 60 + 0.5))
		rim.Transparency = BubbleVeil.RIM
		rim.Parent = frame
		local shine = Instance.new("Frame")
		shine.Name = "Shine"
		shine.BorderSizePixel = 0
		shine.AnchorPoint = Vector2.new(0.5, 0.5)
		shine.Position = UDim2.fromScale(0.3, 0.26)
		shine.Size = UDim2.fromScale(0.22, 0.12)
		shine.Rotation = -35
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = BubbleVeil.SHINE
		shine.ZIndex = 3
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = shine
		shine.Parent = frame
		frame.Parent = gui
		table.insert(pieces, { bubble = bubble, frame = frame, rim = rim, shine = shine })
	end
	return pieces
end

local function resize(piece: Piece, scale: number)
	local width = piece.bubble.width * math.max(scale, 0)
	piece.frame.Size = UDim2.fromOffset(width, width)
end

-- Reduced Motion: every piece `shade` see-through (0 = as drawn, 1 = gone)
local function fade(pieces: { Piece }, fill: Frame, shade: number)
	local s = math.clamp(shade, 0, 1)
	fill.BackgroundTransparency = s
	for _, piece in pieces do
		piece.frame.BackgroundTransparency = s
		piece.rim.Transparency = BubbleVeil.RIM + (1 - BubbleVeil.RIM) * s
		piece.shine.BackgroundTransparency = BubbleVeil.SHINE + (1 - BubbleVeil.SHINE) * s
	end
end

-- Runs `each(t)` every frame until `done(t)`; yields.
local function run(done: (number) -> boolean, each: (number) -> ())
	local began = os.clock()
	while true do
		local t = os.clock() - began
		if done(t) then
			return
		end
		each(t)
		RunService.RenderStepped:Wait()
	end
end

function BubbleVeil.play(
	at: number,
	ready: () -> boolean,
	onCovered: () -> (),
	wait: number,
	out: number
)
	local called = false
	local function once()
		if called then
			return
		end
		called = true
		local ok, problem = pcall(function()
			onCovered()
		end)
		if not ok then
			warn("[BubbleVeil] onCovered failed: " .. tostring(problem))
		end
	end
	task.spawn(function()
		local gui, fill = makeGui()
		local ok, problem = pcall(function()
			gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
			local pieces = makeBubbles(gui)
			local still = reducedMotion()
			local window = BubbleVeil.window(at)
			if still then
				for _, piece in pieces do
					resize(piece, 1)
				end
				fade(pieces, fill, 1)
			end
			run(function(t: number): boolean
				return t >= at
			end, function(t: number)
				if still then
					fade(pieces, fill, 1 - (t - (at - window)) / window)
				else
					for _, piece in pieces do
						resize(piece, BubbleVeil.rise(t, at, piece.bubble.row))
					end
				end
			end)
			-- covered: every bubble full, the fill solid behind them
			for _, piece in pieces do
				resize(piece, 1)
			end
			if still then
				fade(pieces, fill, 0)
			else
				fill.BackgroundTransparency = 0
			end
			run(function(t: number): boolean
				return ready() or t >= wait
			end, function(t: number)
				if not still then
					for index, piece in pieces do
						resize(piece, BubbleVeil.bob(t, index))
					end
				end
			end)
			once()
			RunService.RenderStepped:Wait() -- one covered frame, so what onCovered built is drawn before the reveal
			if not still then
				fill.BackgroundTransparency = 1
			end
			run(function(t: number): boolean
				return t >= out
			end, function(t: number)
				if still then
					fade(pieces, fill, t / math.max(out, 1e-3))
				else
					for _, piece in pieces do
						resize(piece, BubbleVeil.pop(t, piece.bubble.row, out))
					end
				end
			end)
		end)
		gui:Destroy()
		if not ok then
			warn("[BubbleVeil] " .. tostring(problem))
			once() -- the screen still changes, even if the veil broke
		end
	end)
end

return BubbleVeil
