--!strict
-- PerfumeBeat: plays the perfume step as a small rhythm game (switch perfumeBeat, issue 4730; PerfumeBeatRules).
-- ScrubController starts it on the cat in the tub, hands it every press and runs it once a frame; it keeps the step's
-- own clock, finds where on the cat each circle goes, has UI/HUD/BeatCircles draw them, puffs the perfume and plays a
-- note for each hit, and says at the end how many were hit. It sends nothing itself.
--
--   PerfumeBeat.start(cat, params, onHit, onDone)   `params` cast on the cat alone. onHit(hits) after each hit;
--                                         onDone(perfect, good) once, when the last circle's word is gone
--   PerfumeBeat.tick(dt, paused)          once a frame. Paused (the player stepped out, a window is open, the cat
--                                         still turns) the clock stands and no circle shows
--   PerfumeBeat.press(at)                 a press at `at` (InputObject.Position), or nil from a controller, which
--                                         presses the next circle with no aiming
--   PerfumeBeat.stop()                    ends it with nothing said: the cat is gone, or the step was put back
--   PerfumeBeat.running() -> boolean
--   PerfumeBeat.target() -> (Vector3?, number)   the next circle on the cat, in the world, and the seconds to its
--                                         moment (less than 0 after it), for the bottle and the pointer tip
--   PerfumeBeat.shot() -> (Vector3?, number, number)   the circle pressed last, in the world, the seconds since, and
--                                         how many were pressed so far: the bottle sprays at each (perfumeJet)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LiveFlags = require(Shared:WaitForChild("LiveFlags"))
local Moments = require(Shared:WaitForChild("Moments"))
local PerfumeBeatRules = require(Shared:WaitForChild("PerfumeBeatRules"))
local ShowHowRules = require(Shared:WaitForChild("ShowHowRules"))

local Client = script.Parent.Parent
local BeatCircles =
	require(Client:WaitForChild("UI"):WaitForChild("HUD"):WaitForChild("BeatCircles"))
local Comfort = require(Client:WaitForChild("UI"):WaitForChild("Comfort"))

local PerfumeBeat = {}

PerfumeBeat.CUE = "scoreStar" -- the small chime, each hit's a little higher
PerfumeBeat.PITCH = 0.12
PerfumeBeat.SPARKLE = "revealSparkle"

type Play = {
	cat: Model,
	params: RaycastParams,
	run: PerfumeBeatRules.Run,
	clock: number,
	tickedAt: number, -- os.clock() of the last frame that moved the clock; a press between two frames is timed from it
	paused: boolean,
	set: number,
	placed: boolean, -- has each circle its place on the cat yet
	points: { [number]: Vector3 }, -- each circle's place on the cat, once `placed`
	spots: { [number]: Vector2 }, -- and on the screen this frame
	markedAt: { [number]: number },
	hits: number,
	shots: number, -- circles pressed, hit or not
	shotAt: number, -- `clock` at the last of them
	shotOf: number, -- and which circle it was
	onHit: (number) -> (),
	onDone: (number, number) -> (),
}

local play: Play? = nil
local played = 0 -- steps begun this visit: each takes the next set of spots

-- Has this player played it before: on this save, or this visit when the server keeps no steps.
local function first(): boolean
	local saved = ShowHowRules.metList(Players.LocalPlayer:GetAttribute(ShowHowRules.MET_ATTRIBUTE))
	return not ShowHowRules.known(PerfumeBeatRules.STEP_ID, saved, played > 0)
end

function PerfumeBeat.running(): boolean
	return play ~= nil
end

function PerfumeBeat.stop()
	if play ~= nil then
		play = nil
		BeatCircles.close()
	end
end

function PerfumeBeat.start(
	cat: Model,
	params: RaycastParams,
	onHit: (number) -> (),
	onDone: (number, number) -> ()
)
	PerfumeBeat.stop()
	local quick = LiveFlags.isOn(PerfumeBeatRules.QUICK_FLAG)
	local run = PerfumeBeatRules.newRun(first(), quick)
	if quick then
		-- (perfumeQuick, issue 5193) the brush's "So fluffy!" would lie over the first circle
		local WashPops = require(Client:WaitForChild("Effects"):WaitForChild("WashPops")) :: any
		WashPops.hush()
	end
	played += 1
	play = {
		cat = cat,
		params = params,
		run = run,
		clock = 0,
		tickedAt = os.clock(),
		paused = true,
		set = played,
		placed = false,
		points = {},
		spots = {},
		markedAt = {},
		hits = 0,
		shots = 0,
		shotAt = 0,
		shotOf = 0,
		onHit = onHit,
		onDone = onDone,
	}
end

-- A world point in the space of InputObject.Position, or nil behind the camera.
local function onScreen(camera: Camera, point: Vector3): Vector2?
	local at = camera:WorldToScreenPoint(point)
	return if at.Z > 0 then Vector2.new(at.X, at.Y) else nil
end

-- The corners of the cat's box on the screen.
local function boxOf(camera: Camera, box: CFrame, size: Vector3): (Vector2?, Vector2?)
	local low: Vector2? = nil
	local high: Vector2? = nil
	for _, x in { -0.5, 0.5 } do
		for _, y in { -0.5, 0.5 } do
			for _, z in { -0.5, 0.5 } do
				local at = onScreen(camera, box:PointToWorldSpace(size * Vector3.new(x, y, z)))
				if at == nil then
					return nil, nil
				end
				local l, m = low or at, high or at
				low = Vector2.new(math.min(l.X, at.X), math.min(l.Y, at.Y))
				high = Vector2.new(math.max(m.X, at.X), math.max(m.Y, at.Y))
			end
		end
	end
	return low, high
end

-- Finds every circle's place on the cat, once, as the step begins to run.
local function place(p: Play, camera: Camera): boolean
	local box, size = p.cat:GetBoundingBox()
	local low, high = boxOf(camera, box, size)
	if low == nil or high == nil then
		return false
	end
	local side = BeatCircles.side()
	local min, max = BeatCircles.area()
	local zones = BeatCircles.zones()
	local function hit(at: Vector2): (Vector3?, Ray)
		local ray = camera:ScreenPointToRay(at.X, at.Y)
		local result = Workspace:Raycast(ray.Origin, ray.Direction * 200, p.params)
		return if result then result.Position else nil, ray
	end
	local before: { Vector2 } = {}
	for index = 1, PerfumeBeatRules.COUNT do
		local at = PerfumeBeatRules.place(
			index,
			p.set,
			low,
			high,
			side,
			min,
			max,
			zones,
			before,
			function(spot: Vector2): boolean
				return (hit(spot)) ~= nil
			end
		)
		table.insert(before, at)
		local point, ray = hit(at)
		if point == nil then
			-- beside him: as deep as his middle
			local along = (box.Position - ray.Origin):Dot(ray.Direction.Unit)
			point = ray.Origin + ray.Direction.Unit * math.max(along, 1)
		end
		p.points[index] = point :: Vector3
	end
	p.placed = true
	return true
end

function PerfumeBeat.target(): (Vector3?, number)
	local p = play
	local index = if p then PerfumeBeatRules.next(p.run, p.clock) else nil
	if p == nil or index == nil or p.paused then
		return nil, 0
	end
	return p.points[index], PerfumeBeatRules.moment(index, p.run.lead) - p.clock
end

function PerfumeBeat.shot(): (Vector3?, number, number)
	local p = play
	if p == nil or p.shots == 0 then
		return nil, 0, 0
	end
	return p.points[p.shotOf], p.clock - p.shotAt, p.shots
end

-- The puff, the note and, for a Perfect, the sparkle. Effects and Audio are looked up here: this module loads first.
local function cheer(p: Play, index: number, mark: PerfumeBeatRules.Mark)
	local point = p.points[index]
	Moments.PerfumeSpritz:Fire(p.cat, point)
	local Audio = require(Client:WaitForChild("Audio")) :: any
	Audio.play(PerfumeBeat.CUE, { pitch = 1 + (p.hits - 1) * PerfumeBeat.PITCH })
	if mark == "perfect" then
		local Effects = require(Client:WaitForChild("Effects")) :: any
		Effects.burst(PerfumeBeat.SPARKLE, point)
	end
end

function PerfumeBeat.press(at: Vector2?)
	local p = play
	if p == nil or p.paused or not p.placed then
		return
	end
	local now = p.clock + math.clamp(os.clock() - p.tickedAt, 0, PerfumeBeatRules.FRAME)
	local index = if at
		then PerfumeBeatRules.under(p.run, now, at, p.spots, BeatCircles.side())
		else PerfumeBeatRules.next(p.run, now)
	local mark: PerfumeBeatRules.Mark? = if index
		then PerfumeBeatRules.press(p.run, index, now)
		else nil
	if index == nil or mark == nil then
		return
	end
	p.markedAt[index] = now
	p.shots += 1
	p.shotAt, p.shotOf = now, index
	if mark ~= "miss" then
		p.hits += 1
		cheer(p, index, mark)
		p.onHit(p.hits)
	end
end

function PerfumeBeat.tick(dt: number, paused: boolean)
	local p = play
	local camera = Workspace.CurrentCamera
	if p == nil then
		return
	end
	if paused or camera == nil or not BeatCircles.open() then
		if not p.paused then
			p.paused = true
			BeatCircles.close()
		end
		return
	end
	if not p.placed and not place(p, camera) then
		return
	end
	p.paused = false
	p.clock += math.clamp(dt, 0, PerfumeBeatRules.FRAME)
	p.tickedAt = os.clock()
	for _, index in PerfumeBeatRules.expire(p.run, p.clock) do
		p.markedAt[index] = p.clock
	end
	if PerfumeBeatRules.done(p.run, p.clock) then
		BeatCircles.close()
		p.onDone(PerfumeBeatRules.tally(p.run))
		if play == p then
			play = nil -- only now: the pointer tip asks which game is ending as the step moves on
		end
		return
	end
	local still = Comfort.reducedMotion()
	local pad = Comfort.input() == Enum.PreferredInput.Gamepad
	for index = 1, PerfumeBeatRules.COUNT do
		local mark: PerfumeBeatRules.Mark? = p.run.marks[index]
		local since = if mark then p.clock - (p.markedAt[index] or p.clock) else 0
		local at = onScreen(camera, p.points[index])
		p.spots[index] = at :: Vector2
		if
			PerfumeBeatRules.open(p.run, index, p.clock)
			or (mark ~= nil and since < PerfumeBeatRules.MARK)
		then
			BeatCircles.draw(index, at, {
				off = p.clock - PerfumeBeatRules.moment(index, p.run.lead),
				mark = mark,
				since = since,
				still = still,
				pad = pad,
			})
		else
			BeatCircles.draw(index, nil, nil)
		end
	end
end

return PerfumeBeat
