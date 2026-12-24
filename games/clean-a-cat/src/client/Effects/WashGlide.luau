--!strict
-- WashGlide: the move into and out of the wash view as one smooth glide (switch washGlide, issue 3147). Derek,
-- 2026-12-15: "the fun part of the game is meant to be the most polished frictionless experience". Sync's timing run
-- (docs/playtests/2026-12-15-wash-loop-timing.md) saw every way in cut the camera 9 to 14 studs and about 104
-- degrees in one frame, with a 145 to 155 ms hitch, and every way out cut it back 8.5 studs.
--
-- With the switch on, the wash screen (switch washScreen) no longer swaps under the bubble wipe. Instead:
--   * the way in: the camera eases from the player's view to the wash shot over SECONDS (Effects/WashCamera, its
--     glide seconds). A soft veil of the wipe's own soap blue rises over VEIL_IN and is full at the moment the camera
--     is inside the wash room's walls (firstInside, swapAt); there the room is drawn and the spa hidden, then the
--     veil falls over VEIL_OUT while the camera finishes its ease inside the room. Nothing of the spa shows in the
--     room, and the room never shows from outside its walls;
--   * the work the room did in that one frame (a pass over every part in Workspace for the figures, sounds and world
--     guis) is done before it, in slices of SLICE seconds a frame while the camera moves (WashScreenController's
--     prepare). The veil waits for it, MAX_WAIT seconds at most;
--   * the way out: the veil rises over VEIL_IN with the camera still, the spa comes back under it, then the camera
--     eases back to the player's view over SECONDS while the veil falls;
--   * a turn over MAX_TURN degrees, or Reduced Motion, does not glide: the camera cuts under the full veil (a quick
--     fade through the room).
-- The veil is a fade, never a flash: one soft colour, at most one rise and one fall each way.
--
-- Switch washGlideAll (issue 3167): Sync's round 3 timing run (docs/playtests/2026-12-15-wash-loop-timing-r3.md) saw
-- the first wash of a session still cut, in (14.8 studs, 153 degrees) and out (8.8 studs), while later washes glided.
-- The cause is the turn rule above: the first wash's turn was 153 degrees, over MAX_TURN, so it cut by design (most
-- likely the player walks to the tub by hand and stands behind the cat, while Next cat's walk, nextCatCarry, brings
-- later washes in from the front). With the switch on, such a turn swings round the cat instead of cutting: the camera
-- circles the cat (WashCamera.orbitPoint) with the cat held in view, so the turn reads as one move round him and not
-- a pan across the room, and it keeps the glide's turning speed (MAX_TURN in SECONDS), so it takes secondsFor(turn),
-- ORBIT_MAX at most. The way out swings back the same way. Reduced Motion still cuts under the full veil.
--
--   WashGlide.turn(a, b) -> number             degrees between two look directions; pure
--   WashGlide.inside(p, spot, ahead, margin) -> boolean   is `p` inside the wash room on `spot` (facing `ahead`),
--                                              `margin` studs clear of its walls, floor and ceiling; pure
--   WashGlide.firstInside(from, to, spot, ahead) -> number?   the first share (0 to 1) of the straight move from
--                                              `from` to `to` that is inside the room, or nil when `to` is not; pure
--   WashGlide.timeFor(k, seconds?) -> number   seconds into the ease (SECONDS long, or `seconds`) when it has gone
--                                              `k` of the way; pure
--   WashGlide.swapAt(k?, seconds?) -> number   when the veil is full on the way in for a camera inside from `k`; pure
--   WashGlide.secondsFor(turn) -> number       (washGlideAll) how long a glide turning `turn` degrees takes; pure
--   WashGlide.firstInsideAlong(path, spot, ahead) -> number?   firstInside for any path: path(k) is the camera's
--                                              place `k` of the way (the orbit); pure
--   WashGlide.veilShade(t, at) -> number       the veil's transparency `t` seconds into a rise that is full at `at`
--   WashGlide.veil(at, ready, onCovered)       plays the veil: full at `at` seconds, holds until ready() (MAX_WAIT
--                                              at most), calls onCovered once, holds one frame, then falls
--                                              (switch bubbleVeil, issue 4179: as soap bubbles, Effects/BubbleVeil)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WashScreenRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WashScreenRules"))

local WashGlide = {}

WashGlide.FLAG = "washGlide"
WashGlide.SECONDS = 0.35 -- each camera ease, in and out (the issue: about 0.35 s)
WashGlide.VEIL_IN = 0.12 -- the veil's rise
WashGlide.VEIL_OUT = 0.18 -- the veil's fall
WashGlide.MAX_TURN = 120 -- degrees: a bigger turn in 0.35 s can make a player sick, so it fades instead
WashGlide.MAX_WAIT = 0.6 -- seconds the full veil waits for the room's preparation before it swaps anyway
WashGlide.MARGIN = 1.5 -- studs: the camera is this far inside the room's walls when the room appears
WashGlide.SLICE = 0.004 -- seconds of the room's preparation per frame (a 60 fps frame is 16.7 ms)
WashGlide.COLOR = Color3.fromHex("DDF5FF") -- the bubble wipe's own fill (Effects/BubbleWipe.FILL)
WashGlide.ALL_FLAG = "washGlideAll" -- (issue 3167) a turn over MAX_TURN swings round the cat instead of cutting
WashGlide.ORBIT_MAX = 0.6 -- seconds: the longest swing (a half turn takes about 0.53 s at the glide's speed)
WashGlide.BUBBLE_FLAG = "bubbleVeil" -- (issue 4179) the veil is soap bubbles (Effects/BubbleVeil), not one flat colour
WashGlide.PATH_STEPS = 48 -- samples of a path when finding where it enters the room

function WashGlide.turn(a: Vector3, b: Vector3): number
	local la, lb = a.Magnitude, b.Magnitude
	if la < 1e-6 or lb < 1e-6 then
		return 0
	end
	local cos = math.clamp(a:Dot(b) / (la * lb), -1, 1)
	return math.deg(math.acos(cos))
end

function WashGlide.inside(p: Vector3, spot: Vector3, ahead: Vector3, margin: number): boolean
	local flat = Vector3.new(ahead.X, 0, ahead.Z)
	local fx, fz = 0, 1
	if flat.Magnitude > 0.01 then
		fx, fz = flat.X / flat.Magnitude, flat.Z / flat.Magnitude
	end
	local d = p - spot
	local along = d.X * fx + d.Z * fz
	local side = d.X * fz - d.Z * fx
	local h = WashScreenRules.HALF - margin
	return math.abs(along) <= h
		and math.abs(side) <= h
		and d.Y >= margin
		and d.Y <= WashScreenRules.HEIGHT - margin
end

function WashGlide.firstInside(from: Vector3, to: Vector3, spot: Vector3, ahead: Vector3): number?
	local margin = WashGlide.MARGIN
	if not WashGlide.inside(to, spot, ahead, margin) then
		return nil
	end
	if WashGlide.inside(from, spot, ahead, margin) then
		return 0
	end
	-- the room is a box, so the inside part of a straight line is one stretch that ends at `to`: halve the gap
	local out, inn = 0, 1
	for _ = 1, 24 do
		local mid = (out + inn) / 2
		if WashGlide.inside(from:Lerp(to, mid), spot, ahead, margin) then
			inn = mid
		else
			out = mid
		end
	end
	return inn
end

-- (washGlideAll) The same turning speed as a MAX_TURN turn in SECONDS, never shorter than SECONDS nor longer than
-- ORBIT_MAX.
function WashGlide.secondsFor(turn: number): number
	return math.clamp(
		WashGlide.SECONDS * turn / WashGlide.MAX_TURN,
		WashGlide.SECONDS,
		WashGlide.ORBIT_MAX
	)
end

-- (washGlideAll) The first share (0 to 1) of `path` from which the camera stays inside the room, or nil when its end
-- is not inside. A curved path can graze a wall and leave again, so this is where it enters for good: scanned back
-- from the end, then halved down to a fine point.
function WashGlide.firstInsideAlong(
	path: (number) -> Vector3,
	spot: Vector3,
	ahead: Vector3
): number?
	local margin = WashGlide.MARGIN
	local function within(k: number): boolean
		return WashGlide.inside(path(k), spot, ahead, margin)
	end
	if not within(1) then
		return nil
	end
	local n = WashGlide.PATH_STEPS
	for i = n - 1, 0, -1 do
		if not within(i / n) then
			local out, inn = i / n, (i + 1) / n
			for _ = 1, 16 do
				local mid = (out + inn) / 2
				if within(mid) then
					inn = mid
				else
					out = mid
				end
			end
			return inn
		end
	end
	return 0
end

-- WashCamera's ease is (1 - cos(pi u)) / 2, so u = acos(1 - 2k) / pi.
function WashGlide.timeFor(k: number, seconds: number?): number
	local share = math.clamp(k, 0, 1)
	return math.acos(1 - 2 * share) / math.pi * (seconds or WashGlide.SECONDS)
end

-- Never before the veil has had its rise, never after the camera has arrived; at the end when the shot itself is not
-- inside the room (`k` nil).
function WashGlide.swapAt(k: number?, seconds: number?): number
	local length = seconds or WashGlide.SECONDS
	if k == nil then
		return math.max(length, WashGlide.VEIL_IN)
	end
	return math.clamp(
		WashGlide.timeFor(k, length),
		WashGlide.VEIL_IN,
		math.max(length, WashGlide.VEIL_IN)
	)
end

function WashGlide.veilShade(t: number, at: number): number
	local rise = math.max(WashGlide.VEIL_IN, 1e-3)
	return 1 - math.clamp((t - (at - rise)) / rise, 0, 1)
end

local function makeGui(): (ScreenGui, Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CleanACat_Fx_WashGlide"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None -- under the notch too, as the bubble wipe (issue 2275)
	gui.DisplayOrder = 100 -- over every window and the wash interface
	local fill = Instance.new("Frame")
	fill.Name = "Veil"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = WashGlide.COLOR
	fill.BackgroundTransparency = 1
	fill.Size = UDim2.fromScale(1, 1)
	fill.Active = true -- swallows taps while it shows
	fill.Parent = gui
	return gui, fill
end

-- (switch bubbleVeil, issue 4179) The veil as soap bubbles, on the same clock: Effects/BubbleVeil, required only
-- while its switch is on. nil with the switch off, or when it cannot be read.
local function bubbles(): any
	local ok, found = pcall(function(): any
		local LiveFlags =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LiveFlags")) :: any
		if LiveFlags.isOn(WashGlide.BUBBLE_FLAG) ~= true then
			return nil
		end
		return require(script.Parent:WaitForChild("BubbleVeil"))
	end)
	return if ok then found else nil
end

function WashGlide.veil(at: number, ready: () -> boolean, onCovered: () -> ())
	local bubbly = bubbles()
	if bubbly then
		bubbly.play(at, ready, onCovered, WashGlide.MAX_WAIT, WashGlide.VEIL_OUT)
		return
	end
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
			warn("[WashGlide] onCovered failed: " .. tostring(problem))
		end
	end
	task.spawn(function()
		local gui, fill = makeGui()
		local ok, problem = pcall(function()
			gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
			local began = os.clock()
			while true do
				local t = os.clock() - began
				if t >= at then
					break
				end
				fill.BackgroundTransparency = WashGlide.veilShade(t, at)
				RunService.RenderStepped:Wait()
			end
			fill.BackgroundTransparency = 0
			local waited = os.clock()
			while not ready() and os.clock() - waited < WashGlide.MAX_WAIT do
				RunService.RenderStepped:Wait()
			end
			once()
			RunService.RenderStepped:Wait() -- one covered frame, so what onCovered built is drawn before the reveal
			local fell = os.clock()
			while true do
				local t = os.clock() - fell
				if t >= WashGlide.VEIL_OUT then
					break
				end
				fill.BackgroundTransparency = t / WashGlide.VEIL_OUT
				RunService.RenderStepped:Wait()
			end
		end)
		gui:Destroy()
		if not ok then
			warn("[WashGlide] " .. tostring(problem))
			once() -- the screen still changes, even if the veil broke
		end
	end)
end

return WashGlide
