--!strict
-- BuildScene: a ready build stands as a blue ghost, and tapping to finish it plays a builder cutscene (switch
-- buildScene, issue 3329). Derek, 2026-12-16: "the building guy once its done it should instead of construction parts
-- show like a basically entire meshed out thing and when click complete it should basically not let you move and cut
-- your camera to a scene where shows an animation/good vfx scene for the builder with the pieces falling into place and
-- finishing this is still not showing like ive said multiple times make sure this works".
-- The Spa Level ups play an outside scene of the whole front upgrading (switch spaLevelScene, issue 3425). Derek,
-- 2026-12-16: "have the spa level upgrade do an entire animation with vfx from the outside (change the camera view
-- temprarily) of the spa upgrading from the outside".
--
-- Why BuildMoment never showed (issue 3329, root cause): it needs the server's built model in the plot and waits up
-- to 4 s for it (CelebrateController). With spaTidy on a Second, Third or Fourth Tub draws no model, and tier ups, tub
-- looks and looks-only builds have none, so it got the plot and refused in silence. With builderAway on no builder
-- stands at the tap. With catStash on the Build pieces are in ServerStorage, so a client could not draw one early.
-- This scene never waits for the server's model: it is built from the ghost's own copy, made from Assets the moment
-- the build is ready (BuildService brings a ready build's piece out of the stash, AssetStashService.need).
--
--   ghost    every build in the Builds remote's ready list that has a model (a SpaLayout station or a catalogue piece)
--            stands at its real spot as a see-through blue copy, on this device only
--   scene    on the BuildFinished remote for a ghosted build: walking held (ControlHold), open windows closed, the camera
--            cuts to the build framed for this screen (BuildMoment.dropFrame), the builder walks round and hammers,
--            the build's own pieces fall in bottom up with a puff, a thud and a small bounce each while the ghost
--            fades, then sparkles and a glow; the camera and walking come back. The server's real model is hidden
--            while the scene plays and shown at the end; a build the plot draws no model for (spaTidy's tubs) keeps
--            the scene's copy a moment and fades it out
--   level    (spaLevelScene) on BuildFinished for SpaTier2 or SpaTier3: the camera goes out to the street in front of
--            the spa and pushes in slowly; a front the new level replaces lifts away, the new level's show pieces
--            (SpaTierRules: _Show_Tier<n>_) drop in by groups with dust, then a warm outline, sparkles climbing the
--            front and a burst over the roof
--   open     (switch doorOpens, issue 4299) the Cat Hotel opens the closed off back door: its building site comes down
--            and the door swings open (Effects/BuildOpen) in place of a copy of the site dropping in
--   skip     a tap, click or gamepad A after SKIP_AFTER ends a scene at once; everything is put back
--   comfort  Reduced Motion: no camera scene; the ghost stands still and the build just appears (a level gets its
--            outline only)
--   never    during a wash, before the tutorial is done, while another shot has the camera
--   walk     (switch sceneWalk, issue 3725; Derek, 2026-12-21: "the builder animation when finishing looks a little bit
--            buggy when hes teleporting around to complete build") he went round the build in fixed 0.35 s legs
--            whatever their length, facing the build all the while, so a long leg looked like a jump; and a builder
--            far off crossed the room in 0.8 s. Now he walks at SPEED studs a second, facing the way he walks, and
--            turns to the build to hammer; a round that does not fit the scene drops its last spots (BuildScene.route).
--            A builder further off than he can walk in WALK_IN_MAX starts nearer, at the camera's cut.
--   fit      (switch siteFit) a build with a copy at several places (a Rinser on every tub, the seats) is worked at
--            the copy nearest the camera, not round one box over all of them
--   ground   (switch builderGround) he stands on the ground under each spot (BuilderRounds.groundAt), never at a
--            hanging build's floor in the air; out of reach he hammers the air
--   clear    (switch sceneClear; Derek: "certain build completions show your camera in wall instead of showing the
--            animation like wood sign") the shot came from the player's side of the build, and a build on a wall (a
--            sign) put a wall between. Now the shot is tried from that side and then turned round the build
--            (VIEW_TURNS) until the line to it is clear, else the clearest one, pulled in short of what it hits
--            (BuildScene.pickView)
--   at once  (switch buildInstant, issue 4733; Derek, 2026-12-27: "just make it show the build finish scene right away
--            after buying a build") every build is finished as it is bought. No builder and no ghost is seen; the real
--            model is held back until its scene; builds bought in a row wait here and play one after another, each
--            HURRY times faster while another waits, the camera given back between them. A scene first waits a
--            moment for its own things to arrive on this device (the piece leaves the server's stash at the buy)
-- Camera type, subject and CFrame, walking and every moved or hidden part always come back: at the end, on a skip, on
-- a respawn and on an error.
--
-- Client only and cosmetic: the server finishes the build exactly as before; this only listens to the Builds and
-- BuildFinished remotes and never fires one.
--
--   BuildScene.total() -> number                       pure: seconds the build scene takes
--   BuildScene.at(t) -> Beat                           pure: the build scene's state t seconds in
--   BuildScene.pieceFall(t, i, n) -> (number, number)  pure: piece i of n: 0 up to 1 landed, and its bounce in studs
--   BuildScene.ghostFade(landed, n) -> number          pure: the ghost's transparency with `landed` of n pieces in
--   BuildScene.levelTotal() -> number                  pure: seconds the level scene takes
--   BuildScene.levelAt(t) -> LevelBeat                 pure: the level scene's state t seconds in
--   BuildScene.levelFall(t, i, n) -> number            pure: group i of n of the new front, 0 up to 1 landed
--   BuildScene.levelFrame(width, height, vfov, aspect) -> number   pure: how far out the street camera stands so a
--                                                      front `width` wide and `height` tall fits this screen
--   BuildScene.levelPieces(names, tier) -> (new, old)  pure: which show piece names arrive at `tier` and which leave
--   BuildScene.diff(have, want) -> (add, drop)         pure: ghosts to make and to take away
--   BuildScene.start(onStart)                          binds once; onStart closes open windows (EffectsController)
--   BuildScene.owns(id) -> boolean                     a scene took this build's finish just now: BuildMoment stands down
--   BuildScene.boxAround(points) -> (Vector3?, Vector3?) pure: centre and size of the box round world points
--   BuildScene.spotOf(id, near?) -> (Vector3?, Vector3?)  where build `id` will stand in the player's plot (the same
--                                                      placement the ghost uses): its box's centre and size, or nil
--                                                      for a build with no model of its own (builderKit, issue 3349:
--                                                      BuilderRounds sends the builder there); with `near`, only the
--                                                      copy nearest it (siteFit)
--   BuildScene.route(start, stops, workFrom, workTo) -> { Leg }   pure: (sceneWalk) the builder's walk in and round
--   BuildScene.routeAt(legs, t) -> (Vector3, boolean, Vector3)    pure: where he is t seconds in, whether he walks,
--                                                      and the way he walks
--   BuildScene.pickView(usable) -> (number, number)    pure: (sceneClear) which tried shot to use and how far out
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local BuildMoment = require(script.Parent:WaitForChild("BuildMoment"))
local BuildOpen = require(script.Parent:WaitForChild("BuildOpen"))
local BuilderRounds = require(script.Parent:WaitForChild("BuilderRounds"))
local Effects = require(script.Parent)
local GainPop = require(script.Parent:WaitForChild("GainPop"))
local SceneView = require(script.Parent:WaitForChild("SceneView"))

local BuildScene = {}

BuildScene.FLAG = "buildScene"
BuildScene.LEVEL_FLAG = "spaLevelScene"
BuildScene.HOLD = "buildScene" -- ControlHold reason
BuildScene.FOLDER = "CleanACat_Fx_BuildScene"
BuildScene.GHOST_COLOR = Color3.fromRGB(110, 185, 255)
BuildScene.GHOST_SEE = 0.62 -- the ghost's transparency while it waits
BuildScene.SKIP_AFTER = 0.6
BuildScene.OWN_SECONDS = 10 -- how long a finish counts as this scene's (CelebrateController waits up to 4 s)
BuildScene.POLL = 1.5 -- seconds between ghost checks (the plot is redrawn, the switch flips)

BuildScene.IN = 0.45 -- the cut: the camera eases in from just outside its framing
BuildScene.HOLD_GHOST = 0.35 -- the ghost stands alone a moment
BuildScene.WORK = 2.8 -- the pieces drop while the builder works round
BuildScene.FINISH = 0.8 -- sparkles and glow
BuildScene.OUT = 0.45
BuildScene.FALL = 0.42 -- seconds one piece takes to fall
BuildScene.SETTLE = 0.3 -- the last piece lands this long before the work ends
BuildScene.MAX_STEP = 0.28
BuildScene.BOUNCE = 0.18 -- seconds of the small bounce after a piece lands
BuildScene.BOUNCE_UP = 0.22 -- studs
BuildScene.CUT_BACK = 0.12 -- share further out the camera starts its ease in

BuildScene.LEVEL_IN = 0.8
BuildScene.LEVEL_LIFT = 0.7 -- a replaced front lifts away
BuildScene.LEVEL_DROP = 2.8
BuildScene.LEVEL_FINISH = 1.3
BuildScene.LEVEL_OUT = 0.6
BuildScene.LEVEL_FALL = 0.5
BuildScene.LEVEL_GROUPS = 10 -- the new front falls in at most this many groups (also the most dust bursts)
BuildScene.LEVEL_DROP_H = 14 -- studs the new pieces fall from
BuildScene.LEVEL_LIFT_H = 8
BuildScene.LEVEL_PUSH = 0.12 -- share of the distance the camera pushes in over the scene
BuildScene.LEVEL_SPARKLES = 5 -- bursts climbing the front
BuildScene.LEVEL_WAIT = 1.2 -- seconds the new pieces have to arrive before they start falling

BuildScene.WALK_FLAG = "sceneWalk"
BuildScene.FIT_FLAG = "siteFit"
BuildScene.GROUND_FLAG = "builderGround"
BuildScene.CLEAR_FLAG = "sceneClear"
BuildScene.SPEED = 8 -- (sceneWalk) studs a second: a brisk walk, still a walk
BuildScene.MIN_LEG = 0.35 -- seconds the shortest walk between spots takes
BuildScene.MIN_DWELL = 0.6 -- seconds he works at each spot at least; fewer spots when the round can't give that
BuildScene.WALK_IN_MAX = 0.8 -- seconds his walk to the first spot may take
BuildScene.TURN = 12 -- how fast he turns (share of the way per second, eased)
BuildScene.VIEW_TURNS = table.freeze({ 0, 30, -30, 60, -60, 90, -90, 135, -135, 180 }) :: { number } -- degrees
BuildScene.VIEW_GAP = 1.2 -- studs the camera stays short of what it would hit
BuildScene.ROOF_LOOK = 40 -- studs looked up for a roof: under one, the build is inside and so is the camera
BuildScene.WAIST = 1.5 -- studs over his feet the line from the build to a spot of his runs
BuildScene.SURE_FLAG = SceneView.FLAG -- "sceneSure"
BuildScene.HEAD_GAP = 0.3 -- (sceneSure) studs the falling pieces stay under a ceiling
BuildScene.REAL_FLAG = "sceneReal" -- (issue 3979) a build the spa draws nothing for is finished at a real thing
BuildScene.EACH_FLAG = "sceneEach" -- (issue 3980) the builds that had no finish scene get one at a real thing
BuildScene.WALL_SHOW = 16 -- (wallpaperOn) studs of a wall one shot of a wallpaper frames, about as wide as it is tall
BuildScene.WALL_MIN = 8 -- a wall piece under this wide or tall (over a door, beside a window) is no shot
BuildScene.WALL_TRIES = 4 -- stretches of wall tried for a clear shot, nearest the player first
BuildScene.LATE_WAIT = 3 -- (wallpaperOn) seconds a finish waits for the server to put a built wall look on the walls
BuildScene.SPOT_SIZE = Vector3.new(5, 4, 5) -- (sceneEach) the box round a place with no model of its own (a desk spot)
BuildScene.REAL_DROP = 3 -- (sceneReal) studs of room framed over a thing that is worked on, not dropped in
BuildScene.REAL_PUFFS = 4 -- (sceneReal) dust puffs and thuds while the builder works at it
BuildScene.VISIT_FOLDER = "PH_SpaPrototype" -- (sceneReal) ScrubController's folder: the player's own wash tub is in it
BuildScene.TUB_NAME = "CleanACat_Station_Tub" -- (sceneReal) the wash tub's name, whatever its look (ScrubController)
BuildScene.SHOW_FLAG = "finishShow" -- (issue 4142) the first build's finish always shows: see the switch file
BuildScene.WASH_WAIT = 90 -- (finishShow) seconds a finish tapped during a wash waits for the wash to end
BuildScene.EVERY_FLAG = "finishEvery" -- (issue 4159) every build's finish lights up on landing: see the switch file
BuildScene.LOOK_AGAIN = 0.25 -- (finishEvery) seconds between looks for a real thing the server has drawn again
BuildScene.GONE_FLAG = "ghostGone" -- (issue 4210) a ready build's blue copy is never seen: it flickered against other models
BuildScene.CLEAN_FLAG = "dropClean" -- (issue 4177) every build's pieces come in from a distance and in order
BuildScene.LAYER = 0.5 -- (dropClean) studs of height that count as one layer of a build
BuildScene.DROP_LOW = 3 -- (dropClean) with less room than this over a build its pieces also come in from the side
BuildScene.DROP_MIN = 5 -- (dropClean) studs a piece then comes in from, up and from the camera's side together
BuildScene.LIT_FILL = 0.7 -- (finishShow) the landed pieces' light when all have landed: Highlight FillTransparency
BuildScene.LIT_OUTLINE = 0.3 -- and OutlineTransparency (as Effects.glow)
BuildScene.LEVEL_DEPTH = 4 -- (sceneSure) studs deep the spa's front is, as the box the level scene must show
BuildScene.LEVEL_TURNS = table.freeze({ 0, 15, -15, 30, -30, 45, -45, 60, -60 }) :: { number } -- (sceneSure) degrees

BuildScene.QUEUE = 3 -- (buildInstant) builds that may wait for their scene; one bought past that just stands
BuildScene.HURRY = 1.75 -- (buildInstant) how much faster a scene runs while another build waits for its own
BuildScene.TURN_WAIT = 20 -- (buildInstant) seconds a build waits for its turn before it just stands
BuildScene.DOOR_AT = 0.7 -- (buildInstant) seconds into the work the back door swings: no site has to come down first

BuildScene.DUST = BuildMoment.DUST
BuildScene.SPARKLE = BuildMoment.SPARKLE
BuildScene.THUD = BuildMoment.THUD

local function smooth(u: number): number
	local c = math.clamp(u, 0, 1)
	return c * c * (3 - 2 * c)
end

export type Beat = {
	camIn: number, -- 0 to 1
	working: boolean,
	finishing: boolean,
	camOut: number,
	done: boolean,
}

function BuildScene.total(): number
	return BuildScene.IN
		+ BuildScene.HOLD_GHOST
		+ BuildScene.WORK
		+ BuildScene.FINISH
		+ BuildScene.OUT
end

function BuildScene.at(t: number): Beat
	local workFrom = BuildScene.IN + BuildScene.HOLD_GHOST
	local workTo = workFrom + BuildScene.WORK
	local finishTo = workTo + BuildScene.FINISH
	return {
		camIn = smooth(t / BuildScene.IN),
		working = t >= workFrom and t < workTo,
		finishing = t >= workTo,
		camOut = smooth((t - finishTo) / BuildScene.OUT),
		done = t >= BuildScene.total(),
	}
end

-- Piece i of n (1 first, bottom up): how far it has fallen at t (0 still up and unseen, 1 landed), and how high its
-- small bounce lifts it after landing.
function BuildScene.pieceFall(t: number, i: number, n: number): (number, number)
	local workFrom = BuildScene.IN + BuildScene.HOLD_GHOST
	local step = 0
	if n > 1 then
		step = math.min(
			(BuildScene.WORK - BuildScene.FALL - BuildScene.SETTLE - BuildScene.BOUNCE) / (n - 1),
			BuildScene.MAX_STEP
		)
	end
	local since = t - workFrom - (i - 1) * step
	local p = math.clamp(since / BuildScene.FALL, 0, 1)
	local after = since - BuildScene.FALL
	local bounce = 0
	if after > 0 and after < BuildScene.BOUNCE then
		bounce = BuildScene.BOUNCE_UP * math.sin(math.pi * after / BuildScene.BOUNCE)
	end
	return p, bounce
end

-- The ghost fades out as the pieces land: GHOST_SEE with none in, fully gone with all n in.
function BuildScene.ghostFade(landed: number, n: number): number
	if n <= 0 then
		return 1
	end
	local share = math.clamp(landed / n, 0, 1)
	return BuildScene.GHOST_SEE + (1 - BuildScene.GHOST_SEE) * share
end

-- (finishShow, issue 4142) The light on the pieces that have landed: a Highlight's fill and outline transparency with
-- `landed` of `n` pieces in, `camOut` (0 to 1) of the way through the camera's way back. It only grows as pieces land
-- (a step per landing, never a blink) and fades as the scene ends. Pure.
function BuildScene.litAt(landed: number, n: number, camOut: number): (number, number)
	if n <= 0 or landed <= 0 then
		return 1, 1
	end
	local share = math.clamp(landed / n, 0, 1) * (1 - math.clamp(camOut, 0, 1))
	return 1 - (1 - BuildScene.LIT_FILL) * share, 1 - (1 - BuildScene.LIT_OUTLINE) * share
end

-- (dropClean, issue 4177) Does the piece whose middle is at `a` come in before the one at `b`? Layer by layer from
-- the floor up (LAYER studs of height are one layer), and inside a layer from one end of the build to the other
-- along its long side (`alongX`: the world X axis, else Z), so a build goes up like a row being laid and not as
-- pieces popping in here and there. Pure.
function BuildScene.comesBefore(a: Vector3, b: Vector3, alongX: boolean): boolean
	local layerA = math.floor(a.Y / BuildScene.LAYER + 0.5)
	local layerB = math.floor(b.Y / BuildScene.LAYER + 0.5)
	if layerA ~= layerB then
		return layerA < layerB
	end
	local alongA = if alongX then a.X else a.Z
	local alongB = if alongX then b.X else b.Z
	if alongA ~= alongB then
		return alongA < alongB
	end
	return (if alongX then a.Z else a.X) < (if alongX then b.Z else b.X)
end

-- (dropClean) Where a piece comes in from, as an offset from its own spot: `dropH` studs up, and when there is less
-- than DROP_LOW of room over the build (a counter under its window, a mat under the tub, a lamp at the ceiling)
-- also from the camera's side `toward` (flat, unit), so that it travels DROP_MIN studs in all and never just pops
-- in on its spot. Pure.
function BuildScene.comesFrom(dropH: number, toward: Vector3): Vector3
	local up = Vector3.new(0, math.max(dropH, 0), 0)
	if dropH >= BuildScene.DROP_LOW then
		return up
	end
	local flat = Vector3.new(toward.X, 0, toward.Z)
	if flat.Magnitude < 0.05 then
		return up
	end
	return up + flat.Unit * (BuildScene.DROP_MIN - math.max(dropH, 0))
end

export type Leg = { from: Vector3, to: Vector3, at: number, walk: number }

local function legSeconds(a: Vector3, b: Vector3): number
	local d = (b - a).Magnitude
	if d < 0.05 then
		return 0
	end
	return math.max(d / BuildScene.SPEED, BuildScene.MIN_LEG)
end

-- (sceneWalk) The builder's walk: from `start` (where a borrowed builder stands; nil for one that starts at the first
-- spot) to the first of `stops`, then on round them, working at each for the same while, all inside workTo. A start
-- further than WALK_IN_MAX of walking is moved nearer on the same line. Spots are dropped from the end until each
-- gets MIN_DWELL of work; the first is always kept.
function BuildScene.route(
	start: Vector3?,
	stops: { Vector3 },
	workFrom: number,
	workTo: number
): { Leg }
	local legs: { Leg } = {}
	if #stops == 0 then
		return legs
	end
	local first = stops[1]
	local from = start or first
	local reach = BuildScene.SPEED * BuildScene.WALK_IN_MAX
	local gap = from - first
	if gap.Magnitude > reach then
		from = first + gap.Unit * reach
	end
	local walkIn = legSeconds(from, first)
	table.insert(legs, { from = from, to = first, at = 0, walk = walkIn })
	local arrive = math.max(walkIn, workFrom)
	local window = workTo - arrive
	local count = #stops
	local dwell = window
	while count > 1 do
		local walking = 0
		for i = 2, count do
			walking += legSeconds(stops[i - 1], stops[i])
		end
		dwell = (window - walking) / count
		if dwell >= BuildScene.MIN_DWELL then
			break
		end
		count -= 1
	end
	if count == 1 then
		return legs
	end
	local t = arrive
	for i = 2, count do
		t += dwell
		local walk = legSeconds(stops[i - 1], stops[i])
		table.insert(legs, { from = stops[i - 1], to = stops[i], at = t, walk = walk })
		t += walk
	end
	return legs
end

-- (sceneWalk) Where the builder is t seconds in, whether he is walking, and the way he walks (zero when he stands).
function BuildScene.routeAt(legs: { Leg }, t: number): (Vector3, boolean, Vector3)
	if #legs == 0 then
		return Vector3.zero, false, Vector3.zero
	end
	local leg = legs[1]
	for _, each in legs do
		if each.at <= t then
			leg = each
		end
	end
	local into = t - leg.at
	if leg.walk > 0 and into >= 0 and into < leg.walk then
		local flat = Vector3.new(leg.to.X - leg.from.X, 0, leg.to.Z - leg.from.Z)
		return leg.from:Lerp(leg.to, smooth(into / leg.walk)), true, flat
	end
	if into < 0 then
		return leg.from, false, Vector3.zero
	end
	return leg.to, false, Vector3.zero
end

-- (sceneClear) Of the shots tried in VIEW_TURNS order, each with how much of its distance is clear (1 = all of it):
-- the first that is all clear at full distance, else the clearest. Returns its index and the share of the distance to
-- use (at most 1, at least 0.2 so the camera never sits inside the build).
function BuildScene.pickView(usable: { number }): (number, number)
	local best, most = 1, -math.huge
	for i, u in usable do
		if u >= 1 then
			return i, 1
		end
		if u > most then
			best, most = i, u
		end
	end
	if #usable == 0 then
		return 1, 1
	end
	return best, math.clamp(most, 0.2, 1)
end

export type LevelBeat = {
	camIn: number,
	push: number, -- 0 to 1 over the whole scene: the slow push in
	lift: number, -- 0 to 1: the replaced front lifting away
	dropping: boolean,
	finishing: boolean,
	sparkles: number, -- how many of LEVEL_SPARKLES bursts are due
	roof: boolean, -- the burst over the roof is due
	camOut: number,
	done: boolean,
}

function BuildScene.levelTotal(): number
	return BuildScene.LEVEL_IN
		+ BuildScene.LEVEL_LIFT
		+ BuildScene.LEVEL_DROP
		+ BuildScene.LEVEL_FINISH
		+ BuildScene.LEVEL_OUT
end

function BuildScene.levelAt(t: number): LevelBeat
	local liftFrom = BuildScene.LEVEL_IN
	local dropFrom = liftFrom + BuildScene.LEVEL_LIFT
	local dropTo = dropFrom + BuildScene.LEVEL_DROP
	local finishTo = dropTo + BuildScene.LEVEL_FINISH
	local intoFinish = t - dropTo
	local sparkles = 0
	if intoFinish >= 0 then
		local per = (BuildScene.LEVEL_FINISH * 0.7) / BuildScene.LEVEL_SPARKLES
		sparkles = math.clamp(math.floor(intoFinish / per) + 1, 0, BuildScene.LEVEL_SPARKLES)
	end
	return {
		camIn = smooth(t / BuildScene.LEVEL_IN),
		push = smooth(t / finishTo),
		lift = smooth((t - liftFrom) / BuildScene.LEVEL_LIFT),
		dropping = t >= dropFrom and t < dropTo,
		finishing = t >= dropTo,
		sparkles = sparkles,
		roof = intoFinish >= BuildScene.LEVEL_FINISH * 0.75,
		camOut = smooth((t - finishTo) / BuildScene.LEVEL_OUT),
		done = t >= BuildScene.levelTotal(),
	}
end

-- Group i of n of the new front: 0 still up, 1 landed. The groups start one after another and the last lands before
-- the drop ends.
function BuildScene.levelFall(t: number, i: number, n: number): number
	local dropFrom = BuildScene.LEVEL_IN + BuildScene.LEVEL_LIFT
	local step = 0
	if n > 1 then
		step = (BuildScene.LEVEL_DROP - BuildScene.LEVEL_FALL - 0.2) / (n - 1)
	end
	return math.clamp((t - dropFrom - (i - 1) * step) / BuildScene.LEVEL_FALL, 0, 1)
end

-- How far from the front the street camera stands so a front `width` wide and `height` tall fits a screen `aspect`
-- (width over height) wide with vertical field of view `vfov` degrees; a phone in either way round too.
function BuildScene.levelFrame(width: number, height: number, vfov: number, aspect: number): number
	local tanV = math.tan(math.rad(math.clamp(vfov, 20, 100)) / 2)
	local halfH = height / 2 + 2
	local halfW = width / 2 + 3
	local dist = math.max(halfH / tanV, halfW / (tanV * math.max(aspect, 0.4))) * 1.1
	return math.clamp(dist, 25, 140)
end

-- Of the show piece names in a plot, the ones a spa reaching `tier` gains (they start at that tier) and the ones it
-- loses (a TierOnly front of the tier before). Uses SpaTierRules' name rule.
function BuildScene.levelPieces(names: { string }, tier: number): ({ string }, { string })
	local gained: { string } = {}
	local lost: { string } = {}
	for _, name in names do
		local only = string.match(name, "_Show_TierOnly(%d+)_")
		local from = only or string.match(name, "_Show_Tier(%d+)_")
		local n = if from then tonumber(from) else nil
		if n ~= nil then
			if n == tier then
				table.insert(gained, name)
			elseif only ~= nil and n == tier - 1 then
				table.insert(lost, name)
			end
		end
	end
	return gained, lost
end

-- Ghost ids to make (in want, not in have) and to take away (in have, not in want), each sorted.
function BuildScene.diff(
	have: { [string]: boolean },
	want: { [string]: boolean }
): ({ string }, { string })
	local add: { string } = {}
	local drop: { string } = {}
	for id in want do
		if not have[id] then
			table.insert(add, id)
		end
	end
	for id in have do
		if not want[id] then
			table.insert(drop, id)
		end
	end
	table.sort(add)
	table.sort(drop)
	return add, drop
end

-- From here on: instances. Nothing below runs in the specs.

type Ghost = {
	id: string,
	holder: Model, -- the ghost copies, one per placement
	parts: { BasePart },
	sources: { { asset: Model, at: CFrame } },
	plot: Model,
	real: boolean?, -- (sceneReal) no copies: the scene plays on a real thing (BuildScene.subjectOf)
}

-- (sceneReal) The real thing a build with no model of its own is finished at: its box, its model when it stands, and
-- what the player gains there as a picture (an Icons.IMAGES key) and a short word.
export type Subject = {
	model: Model?,
	box: CFrame,
	size: Vector3,
	icon: string?,
	gain: string?,
	opens: boolean?, -- (doorOpens) a closed off spot this build opens: its site comes down and its door swings open
	stands: boolean?, -- (doorOpens) `model` is already the open doorway, not the closed one
	drops: boolean?, -- (finishShow) a copy of `model` drops in piece by piece while the real one is hidden
	place: boolean?, -- (sceneEach) a place with no model of its own (a desk spot): `model` is nil by design
	-- (wallpaperOn) a thing too wide to frame whole (a room's wallpaper): the stretches of it a shot may frame.
	-- `box` and `size` are the first of them
	parts: { Section }?,
}
export type Section = { box: CFrame, size: Vector3 }

local ghosts: { [string]: Ghost } = {}
local owned: { [string]: number } = {} -- build id -> os.clock() its scene began
local readyIds: { [string]: boolean } = {}
local builtIds: { [string]: boolean } = {}
local started = false
local playing = false
local playingId: string? = nil -- the build whose scene plays or played last
local onWindows: (() -> ())? = nil

local Shared: Instance? = nil
local function shared(name: string): any
	local folder = Shared or ReplicatedStorage:WaitForChild("Shared")
	Shared = folder
	return require((folder :: Instance):WaitForChild(name) :: ModuleScript) :: any
end

local function isOn(key: string): boolean
	local ok, on = pcall(function(): boolean
		return shared("LiveFlags").isOn(key) == true
	end)
	return ok and on
end

-- (buildInstant, issue 4733) builds take no time: bought is built.
local function allNow(): boolean
	return shared("BuildRules").allNow(isOn)
end

local function controlHold(hold: boolean)
	local client = script.Parent.Parent
	local spa = if client then client:FindFirstChild("Spa") else nil
	local module = if spa then spa:FindFirstChild("ControlHold") else nil
	if module and module:IsA("ModuleScript") then
		local ok, ControlHold = pcall(require, module)
		if ok and type(ControlHold) == "table" and type(ControlHold.set) == "function" then
			pcall(ControlHold.set, BuildScene.HOLD, hold)
		end
	end
end

local function partsOf(root: Instance): { BasePart }
	local list: { BasePart } = {}
	if root:IsA("BasePart") then
		table.insert(list, root :: BasePart)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d :: BasePart)
		end
	end
	return list
end

local function myPlot(): (Model?, number?)
	local SpaLayout = shared("SpaLayout")
	local slot = SpaLayout.slotOf(Players.LocalPlayer)
	if slot == nil then
		return nil, nil
	end
	return SpaLayout.plotModel(slot), slot
end

-- A scenery copy of `asset` at `at`: anchored, touches and taps nothing, no scripts, prompts, sounds or lights.
local function sceneryCopy(asset: Model, at: CFrame): Model?
	local was = asset.Archivable
	asset.Archivable = true
	local ok, made = pcall(function(): Instance
		return asset:Clone()
	end)
	asset.Archivable = was
	if not ok or not (made and made:IsA("Model")) then
		return nil
	end
	local copy = made :: Model
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("ModuleScript")
			or d:IsA("Sound")
			or d:IsA("Light")
			or d:IsA("ParticleEmitter")
			or d:IsA("BillboardGui")
		then
			d:Destroy()
		end
	end
	copy:PivotTo(at)
	return copy
end

-- Tints a copy into the blue ghost: flat blue, see-through, no textures, no shadow.
local function tint(copy: Model)
	local gone = isOn(BuildScene.GONE_FLAG) or allNow()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Color = BuildScene.GHOST_COLOR
			p.Material = Enum.Material.SmoothPlastic
			-- (ghostGone, issue 4210; Derek: "the finished building blue outline z fights with other models and looks
			-- buggy maybe just leage it out") the copy stays for the scene's sums but is never seen: the pill, the
			-- Build window and the builder say a build is ready
			p.Transparency = if gone then 1 else math.max(p.Transparency, BuildScene.GHOST_SEE)
			p.CastShadow = false
		elseif
			d:IsA("Decal")
			or d:IsA("Texture")
			or d:IsA("SurfaceAppearance")
			or d:IsA("SurfaceGui")
		then
			d:Destroy()
		end
	end
end

-- Where build `id`'s model stands in the player's plot and what it is: one entry for a station, one per spot for a
-- catalogue piece (the Rinser on each tub). Empty for a build with no model of its own.
-- (finishShow, issue 4142) A copy of a real thing as the player sees it now, to drop in piece by piece in its finish
-- scene: anchored, touches and taps nothing, no scripts, sounds, lights, particles, beams or signs, and without the
-- parts that are hidden on this device (ScrubController hides the pieces of the tub looks not worn) or see-through.
local function standIn(real: Model): Model?
	local was = real.Archivable
	real.Archivable = true
	local ok, made = pcall(function(): Instance
		return real:Clone()
	end)
	real.Archivable = was
	if not ok or not (made and made:IsA("Model")) then
		return nil
	end
	local copy = made :: Model
	local theirs = real:GetDescendants()
	local ours = copy:GetDescendants()
	local paired = #theirs == #ours -- a part that may not be copied shifts the lists: then only its own look counts
	local gone: { Instance } = {}
	for i, d in ours do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			local source: Instance? = if paired then theirs[i] else nil
			local hidden = p.Transparency >= 0.99
				or (
					source ~= nil
					and source:IsA("BasePart")
					and (source :: BasePart).LocalTransparencyModifier >= 0.99
				)
			if hidden then
				table.insert(gone, d)
			else
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("ModuleScript")
			or d:IsA("Sound")
			or d:IsA("Light")
			or d:IsA("ParticleEmitter")
			or d:IsA("Beam")
			or d:IsA("Trail")
			or d:IsA("BillboardGui")
			or d:IsA("Highlight")
		then
			table.insert(gone, d)
		end
	end
	for _, d in gone do
		d:Destroy()
	end
	return copy
end

-- (finishShow) Hides a real thing on this device while its copy plays, particles and beams too; the function it
-- returns puts everything back as it was.
local function veilReal(real: Model): () -> ()
	local seen: { [BasePart]: number } = {}
	local ran: { [Instance]: boolean } = {}
	for _, d in real:GetDescendants() do
		if d:IsA("BasePart") then
			local part = d :: BasePart
			seen[part] = part.LocalTransparencyModifier
			part.LocalTransparencyModifier = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			local fx = d :: any
			if fx.Enabled == true then
				ran[d] = true
				fx.Enabled = false
			end
		end
	end
	return function()
		for part, was in seen do
			if part.Parent then
				part.LocalTransparencyModifier = was
			end
		end
		for fx in ran do
			if fx.Parent then
				(fx :: any).Enabled = true
			end
		end
	end
end

-- The second result is true when a place has no model on this device yet (it is still on its way from the server).
local function sourcesFor(
	id: string,
	plot: Model,
	slot: number,
	builtNow: { [string]: boolean }?,
	site: boolean?
): ({ { asset: Model, at: CFrame } }, boolean)
	local out: { { asset: Model, at: CFrame } } = {}
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	if assets == nil then
		return out, false
	end
	local SpaLayout = shared("SpaLayout")
	for _, entry in SpaLayout.STATIONS do
		if entry.id == id then
			-- (sceneReal, issue 3979) a tub the tidy spa never draws gets no copy: before, a full size tub stood
			-- as a ghost, dropped in on the finish and faded away
			-- (`site`: where the builder works while it builds stays the tub's place, BuildScene.spotOf)
			if
				not site
				and isOn(BuildScene.REAL_FLAG)
				and isOn(SceneView.FLAG)
				and SpaLayout.tidyHides(id, isOn(SpaLayout.TIDY_FLAG))
			then
				return out, false
			end
			local asset = assets:FindFirstChild(entry.asset)
			if asset and asset:IsA("Model") then
				table.insert(
					out,
					{ asset = asset :: Model, at = SpaLayout.slotSpot(entry.spot, slot) }
				)
			end
			return out, asset == nil
		end
	end
	local CatalogueRules = shared("CatalogueRules")
	if not isOn(CatalogueRules.FLAG) then
		return out, false
	end
	local BuildRules = shared("BuildRules")
	local stations: { [string]: boolean } = { [id] = true }
	for built in builtNow or builtIds do
		stations[built] = true
	end
	-- (sceneSure, issue 3944) only where the server will stand it (CatalogueService's own filters): no Rinser over a
	-- tub the tidy spa does not draw, and no ghost at all for a build that draws nothing (a parked build, the
	-- wallpaper while it is a look). Before, such a ghost made the scene's box room sized.
	local stands: ((string) -> boolean)? = nil
	local hides: ((string) -> boolean)? = nil
	if isOn(SceneView.FLAG) then
		local BuildLineRules = shared("BuildLineRules")
		local tidy = isOn(SpaLayout.TIDY_FLAG)
		local park = isOn(BuildLineRules.PARK_FLAG)
		local plain = isOn(CatalogueRules.PLAIN_FLAG) or isOn(CatalogueRules.LOOKS_FLAG)
		stands = function(station: string): boolean
			return not SpaLayout.tidyHides(station, tidy)
		end
		hides = function(other: string): boolean
			return BuildLineRules.hidden(other, park) or CatalogueRules.plainHides(other, plain)
		end
	end
	local ok, list = pcall(CatalogueRules.placements, stations, function(other: string): boolean
		return BuildRules.shown(other, isOn)
	end, stands, hides, SpaLayout.counterWall())
	if not ok or type(list) ~= "table" then
		return out, false
	end
	local missing = false
	local prefix = `{id}_`
	for _, entry in list :: { any } do
		if type(entry.key) == "string" and string.sub(entry.key, 1, #prefix) == prefix then
			local name = CatalogueRules.modelFor(entry.model, SpaLayout.inside())
			local asset = assets:FindFirstChild(name)
			local spot = plot:FindFirstChild(entry.spot, true)
			local at: CFrame? = nil
			if spot and spot:IsA("Attachment") then
				at = if not entry.tub
					then (spot :: Attachment).WorldCFrame
					elseif entry.spot == "SpotTub" then SpaLayout.slotTubSpot(slot)
					else SpaLayout.slotSpot(entry.spot, slot)
			elseif SpaLayout.plotSpot(entry.spot) ~= nil then
				at = SpaLayout.slotSpot(entry.spot, slot)
			end
			if asset and asset:IsA("Model") and at then
				table.insert(out, { asset = asset :: Model, at = at })
			elseif asset == nil and at then
				missing = true
			end
		end
	end
	return out, missing
end

function BuildScene.boxAround(points: { Vector3 }): (Vector3?, Vector3?)
	local low: Vector3? = nil
	local high: Vector3? = nil
	for _, p in points do
		local l, h = low or p, high or p
		low = Vector3.new(math.min(l.X, p.X), math.min(l.Y, p.Y), math.min(l.Z, p.Z))
		high = Vector3.new(math.max(h.X, p.X), math.max(h.Y, p.Y), math.max(h.Z, p.Z))
	end
	if low == nil or high == nil then
		return nil, nil
	end
	local a, b = low :: Vector3, high :: Vector3
	return (a + b) / 2, b - a
end

function BuildScene.spotOf(id: string, near: Vector3?): (Vector3?, Vector3?)
	local plot, slot = myPlot()
	if plot == nil or slot == nil then
		return nil, nil
	end
	local ok, sources = pcall(function(): { { asset: Model, at: CFrame } }
		return (sourcesFor(id, plot :: Model, slot :: number, nil, true))
	end)
	if not ok or type(sources) ~= "table" then
		return nil, nil
	end
	if near ~= nil and #sources > 1 then
		-- (siteFit) only the copy nearest `near`
		local best, bestD = sources[1], math.huge
		for _, source in sources do
			local d = (source.at.Position - near).Magnitude
			if d < bestD then
				best, bestD = source, d
			end
		end
		sources = { best }
	end
	local points: { Vector3 } = {}
	for _, source in sources do
		local boxCf, size = source.asset:GetBoundingBox()
		local cf = source.at * source.asset:GetPivot():ToObjectSpace(boxCf)
		local h = size / 2
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				for _, z in { -1, 1 } do
					local corner: Vector3 = cf * Vector3.new(h.X * x, h.Y * y, h.Z * z)
					table.insert(points, corner)
				end
			end
		end
	end
	return BuildScene.boxAround(points)
end

-- (sceneReal) The player's own wash tub: its model when it stands (ScrubController builds it on this device), else
-- the place it will stand.
local function ownTub(slot: number): (Model?, CFrame, Vector3)
	local SpaLayout = shared("SpaLayout")
	local spot: CFrame = SpaLayout.slotTubSpot(slot)
	local folder = Workspace:FindFirstChild(BuildScene.VISIT_FOLDER)
	if folder then
		for _, d in folder:GetDescendants() do
			if
				d.Name == BuildScene.TUB_NAME
				and d:IsA("Model")
				and ((d :: Model):GetPivot().Position - spot.Position).Magnitude < 4
			then
				local box, size = (d :: Model):GetBoundingBox()
				return d :: Model, box, size
			end
		end
	end
	local size = Vector3.new(6, 4, 5)
	return nil, spot * CFrame.new(0, size.Y / 2, 0), size
end

-- Does a thing of size `otherSize` stand on a build of size `size`? `at` is the thing's middle in the build's own
-- box (box:PointToObjectSpace). Yes when its middle is over the build's top face and its underside is at that
-- face (within half a stud under it, a stud over it). Pure.
function BuildScene.standsOn(at: Vector3, size: Vector3, otherSize: Vector3): boolean
	if math.abs(at.X) > size.X / 2 or math.abs(at.Z) > size.Z / 2 then
		return false
	end
	local under = at.Y - otherSize.Y / 2
	return under >= size.Y / 2 - 0.5 and under <= size.Y / 2 + 1
end

-- The player's own wash tub as the camera must know it. ScrubController builds it on this device outside the plot,
-- so SceneView.extras(plot) never met its water, foam and bubbles (CanQuery off): a jug on the far rim was framed
-- from behind the bubbles. `carried` holds the tub when it stands on the box (the first tub's mat): the mat is then
-- looked for past the tub, or its finish had no scene at all, its middle being under the tub. Found by the scene
-- check once the tub stood in its world (issue 3979).
local function tubFor(
	box: CFrame,
	size: Vector3,
	skip: { Instance }
): ({ SceneView.Extra }, { Instance })
	local _, slot = myPlot()
	if slot == nil then
		return {}, {}
	end
	local tub = ownTub(slot)
	if tub == nil then
		return {}, {}
	end
	local tubBox, tubSize = tub:GetBoundingBox()
	local carried: { Instance } = {}
	if BuildScene.standsOn(box:PointToObjectSpace(tubBox.Position), size, tubSize) then
		table.insert(carried, tub)
	end
	return SceneView.extras(tub, skip), carried
end

-- (sceneEach) What build `id` gives, as the picture and digits its Build row shows (BuildViewRules.bitsOf): the
-- last bit is the bonus. nil when the row has only words.
local function gainOf(id: string): (string?, string?)
	local BuildViewRules = shared("BuildViewRules")
	local CatalogueRules = shared("CatalogueRules")
	local perk = CatalogueRules.perk(id, isOn(CatalogueRules.BIG_FLAG))
	local bits = BuildViewRules.bitsOf(id, perk, nil)
	local bit = bits[#bits]
	if bit == nil then
		return nil, nil
	end
	return bit.icon, bit.text
end

-- (sceneEach) The real thing of a build that has no model of its own, by what it changes:
--   CatHotel            the back door, which opens (the hotel stands behind it)
--   HotelRoom3, 4       the room's bed where the hotel has rooms, else the check-in desk where its guests wait
--   Rinser2 (the hose)  the player's own tub: it has no model since issue 2538, the rinse is faster
--   TubLook1 to 4       the player's own tub: while they take time, and with buildInstant (with tubNow alone they are
--                       built on purchase and the new tub's own reveal is Effects/LaunchFx)
--   BubbleWallpaper     (wallpaperOn, issue 3994) the wallpaper once the server has put it on the walls: the
--                       biggest piece of it a player sees, one wall's paper. Without that switch, or while
--                       another wallpaper is on, nothing in the spa changes when it finishes: no scene.
local function eachSubject(id: string, plot: Model, slot: number): Subject?
	local HotelRules = shared("HotelRules")
	local SpaLayout = shared("SpaLayout")
	if shared("CatalogueRules").LOOK_ONLY[id] then
		if not BuildScene.arrivesLate(id) then
			return nil
		end
		local PassWearRules = shared("PassWearRules")
		for _, child in plot:GetChildren() do
			if
				child.Name == PassWearRules.THEME_MODEL
				and child:IsA("Model")
				and child:GetAttribute("PassThemeId") == id
			then
				-- too wide to frame whole: the shot frames one stretch of one wall (the inside walls with
				-- themeInside, else the whole look's pieces)
				local inside = child:FindFirstChild(shared("ThemeInsideRules").MODEL)
				local parts: { Section } = {}
				local most = 0
				for _, d in (inside or child):GetDescendants() do
					if d:IsA("BasePart") and d.Transparency < 0.9 then
						for _, cut in
							BuildScene.stretches(d.Size, BuildScene.WALL_SHOW, BuildScene.WALL_MIN)
						do
							local part: Section =
								{ box = d.CFrame * CFrame.new(cut.at), size = cut.size }
							local face = math.max(cut.size.X, cut.size.Z) * cut.size.Y
							-- the biggest stretch first: it is what the builder goes to when no shot is found
							table.insert(parts, if face > most then 1 else #parts + 1, part)
							most = math.max(most, face)
						end
					end
				end
				if #parts == 0 then
					return nil
				end
				local icon, gain = gainOf(id)
				return {
					model = child :: Model,
					box = parts[1].box,
					size = parts[1].size,
					icon = icon,
					gain = gain,
					parts = parts,
				}
			end
		end
		return nil
	end
	local folder = plot:FindFirstChild(SpaLayout.STATIONS_FOLDER)
	if id == HotelRules.ID then
		local ExpansionRules = shared("ExpansionRules")
		local door = if folder then folder:FindFirstChild(ExpansionRules.MODEL_NAME) else nil
		if door == nil or not door:IsA("Model") then
			return nil
		end
		local box, size = (door :: Model):GetBoundingBox()
		return {
			model = door :: Model,
			box = box,
			size = size,
			icon = "Hotel",
			gain = "Open",
			opens = isOn(BuildOpen.FLAG),
			stands = (door :: Model):GetAttribute(ExpansionRules.ATTRIBUTE) == true,
		}
	end
	for room, build in HotelRules.ROOM_BUILDS do
		if build == id then
			local hotel = if folder then folder:FindFirstChild(HotelRules.AREA_NAME) else nil
			if hotel == nil then
				return nil
			end
			local spot = hotel:FindFirstChild(`{HotelRules.ROOM_SPOT_PREFIX}{room}`, true)
				or hotel:FindFirstChild(HotelRules.DESK_SPOT, true)
			if spot == nil or not spot:IsA("Attachment") then
				return nil
			end
			local size = BuildScene.SPOT_SIZE
			local at = (spot :: Attachment).WorldPosition
			local icon, gain = gainOf(id)
			return {
				model = nil,
				box = CFrame.new(at.X, at.Y + size.Y / 2 - 0.5, at.Z),
				size = size,
				icon = icon,
				gain = gain,
				place = true,
			}
		end
	end
	local BuildRules = shared("BuildRules")
	local item = BuildRules.ITEMS[id]
	local onTub = id == "Rinser2"
		or (
			item ~= nil
			and item.alsoFlag == "tubLook"
			and (BuildRules.allNow(isOn) or not BuildRules.instant(id, isOn))
		)
	if onTub then
		local model, box, size = ownTub(slot)
		local icon, gain = gainOf(id)
		return { model = model, box = box, size = size, icon = icon, gain = gain }
	end
	return nil
end

-- (wallpaperOn, issue 3994) Pure. The stretches a shot may frame of a flat upright piece of `size` (a wall's paper):
-- cut along its long flat side into equal lengths of about `show` studs, each the piece's full height. `at` is a
-- stretch's middle in the piece's own frame. None for a piece under `least` long or tall.
function BuildScene.stretches(
	size: Vector3,
	show: number,
	least: number
): { { at: Vector3, size: Vector3 } }
	local alongX = size.X >= size.Z
	local long = if alongX then size.X else size.Z
	local list: { { at: Vector3, size: Vector3 } } = {}
	if long < least or size.Y < least or show <= 0 then
		return list
	end
	local n = math.max(1, math.floor(long / show + 0.5))
	local each = long / n
	for i = 1, n do
		local o = -long / 2 + each * (i - 0.5)
		table.insert(list, {
			at = if alongX then Vector3.new(o, 0, 0) else Vector3.new(0, 0, o),
			size = if alongX
				then Vector3.new(each, size.Y, size.Z)
				else Vector3.new(size.X, size.Y, each),
		})
	end
	return list
end

-- (wallpaperOn, issue 3994) Is build `id`'s real thing only put in the plot as the build finishes (a built wall
-- look the server puts on the walls)? Its scene then waits up to LATE_WAIT for it.
function BuildScene.arrivesLate(id: string): boolean
	local PassWearRules = shared("PassWearRules")
	return isOn(BuildScene.EACH_FLAG)
		and isOn(SceneView.FLAG)
		and isOn(PassWearRules.BUILT_FLAG)
		and isOn(PassWearRules.BUILT_ON_FLAG)
		and shared("CatalogueRules").LOOK_ONLY[id] == true
end

-- (sceneReal, issue 3979) The real thing build `id`'s finish scene plays on, for a build the spa draws nothing for;
-- nil for every other build and with the switch off. A Second, Third or Fourth Tub the tidy spa hides: the player's
-- own tub, which pays BuildRules.TUB_HAND_BONUS more for every cat washed by hand. (sceneEach, issue 3980) And the
-- builds that never had a model: eachSubject.
function BuildScene.subjectOf(id: string): Subject?
	if not isOn(SceneView.FLAG) then
		return nil
	end
	local plot, slot = myPlot()
	if plot == nil or slot == nil then
		return nil
	end
	local SpaLayout = shared("SpaLayout")
	if isOn(BuildScene.REAL_FLAG) and SpaLayout.tidyHides(id, isOn(SpaLayout.TIDY_FLAG)) then
		local BuildRules = shared("BuildRules")
		local model, box, size = ownTub(slot)
		return {
			model = model,
			box = box,
			size = size,
			icon = "Coins",
			gain = `+{BuildRules.TUB_HAND_BONUS} a cat`,
			drops = isOn(BuildScene.SHOW_FLAG),
		}
	end
	if isOn(BuildScene.EACH_FLAG) then
		return eachSubject(id, plot, slot)
	end
	return nil
end

local function sceneFolder(): Folder
	local found = Workspace:FindFirstChild(BuildScene.FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = BuildScene.FOLDER
	made.Parent = Workspace
	return made
end

local function dropGhost(id: string)
	local ghost = ghosts[id]
	ghosts[id] = nil
	if ghost then
		ghost.holder:Destroy()
	end
end

local function makeGhost(id: string): Ghost?
	local plot, slot = myPlot()
	if plot == nil or slot == nil then
		return nil
	end
	local sources = sourcesFor(id, plot, slot)
	local real = false
	if #sources == 0 then
		-- (sceneReal) no copy to show while it waits (nothing new will stand, and an outline on the wash tub would
		-- be construction in the wash view), but its finish has a scene
		if BuildScene.subjectOf(id) == nil then
			return nil
		end
		real = true
	end
	local holder = Instance.new("Model")
	holder.Name = `Ghost_{id}`
	for _, source in sources do
		local copy = sceneryCopy(source.asset, source.at)
		if copy then
			tint(copy)
			copy.Parent = holder
		end
	end
	holder.Parent = sceneFolder()
	local ghost: Ghost = {
		id = id,
		holder = holder,
		parts = partsOf(holder),
		sources = sources,
		plot = plot,
		real = real,
	}
	ghosts[id] = ghost
	return ghost
end

-- Brings the ghosts in line with the ready builds (and the plot: a redrawn or new plot draws them again).
local function reconcile()
	local want: { [string]: boolean } = {}
	local plot = myPlot()
	if isOn(BuildScene.FLAG) and plot ~= nil then
		for id in readyIds do
			want[id] = true
		end
	end
	local have: { [string]: boolean } = {}
	for id, ghost in ghosts do
		if ghost.plot ~= plot or ghost.holder.Parent == nil then
			dropGhost(id)
		else
			have[id] = true
		end
	end
	local add, drop = BuildScene.diff(have, want)
	for _, id in drop do
		if owned[id] == nil or os.clock() - owned[id] > BuildScene.OWN_SECONDS then
			dropGhost(id)
		end
	end
	for _, id in add do
		makeGhost(id)
	end
end

local function windowsClosed()
	local close = onWindows
	if close then
		pcall(close)
	end
end

local function cameraFree(): Camera?
	local camera = Workspace.CurrentCamera
	if camera == nil or camera.CameraType == Enum.CameraType.Scriptable then
		return nil
	end
	return camera
end

-- `early` (finishShow): a build's finish the player tapped also plays before the tutorial's end mark.
local function canPlay(early: boolean?): boolean
	local player = Players.LocalPlayer
	return not playing
		and not BuildMoment.busy()
		and player ~= nil
		and (early == true or player:GetAttribute(BuildMoment.TUTORIAL_DONE) == true)
		and not BuildMoment.inWash()
		and cameraFree() ~= nil
end

-- (buildInstant, issue 4733) A build bought and built, waiting for its scene. `show` lets its real model be seen.
type Waiting = { id: string, play: () -> (), show: () -> () }
local waiting: { Waiting } = {}

-- A scene's own clock: seconds since it began, running HURRY times faster while another build waits for its scene.
local function sceneClock(): () -> number
	local clock = 0
	local last = os.clock()
	return function(): number
		local now = os.clock()
		clock += (now - last) * (if #waiting > 0 then BuildScene.HURRY else 1)
		last = now
		return clock
	end
end

type Restore = {
	camera: Camera,
	from: CFrame,
	typeWas: Enum.CameraType,
	subjectWas: (BasePart | Humanoid)?,
}

local function grabCamera(camera: Camera): Restore
	return {
		camera = camera,
		from = camera.CFrame,
		typeWas = camera.CameraType,
		subjectWas = camera.CameraSubject,
	}
end

local function giveCamera(restore: Restore)
	local cam = Workspace.CurrentCamera or restore.camera
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	cam.CFrame = restore.from
	if restore.subjectWas and restore.subjectWas.Parent then
		cam.CameraSubject = restore.subjectWas
	elseif humanoid then
		cam.CameraSubject = humanoid :: Humanoid
	end
	cam.CameraType = restore.typeWas
end

-- A tap, click or gamepad A after SKIP_AFTER calls `skip`; a touch the game already used does not (gamepad A
-- is also jump, so it can arrive as used and still skips). Returns the connection.
local function skipOn(began: number, skip: () -> ()): RBXScriptConnection
	return UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed and input.KeyCode ~= Enum.KeyCode.ButtonA then
			return
		end
		local kind = input.UserInputType
		if
			os.clock() - began >= BuildScene.SKIP_AFTER
			and (
				kind == Enum.UserInputType.Touch
				or kind == Enum.UserInputType.MouseButton1
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			skip()
		end
	end)
end

-- The server's own model of build `id` in `plot`, hidden by LocalTransparencyModifier while the scene plays; a
-- watcher catches it when the server draws it after the scene began. Returns the hidden parts and a stop function.
local function hideReal(id: string, plot: Model): ({ [BasePart]: boolean }, () -> ())
	local hidden: { [BasePart]: boolean } = {}
	local SpaLayout = shared("SpaLayout")
	local CatalogueRules = shared("CatalogueRules")
	local prefix = `{id}_`
	local function isReal(model: Instance): boolean
		local parent = model.Parent
		if parent == nil or not model:IsA("Model") then
			return false
		end
		if parent.Name == SpaLayout.STATIONS_FOLDER and model.Name == id then
			return model:GetAttribute("Built") ~= false
		end
		return parent.Name == CatalogueRules.FOLDER and string.sub(model.Name, 1, #prefix) == prefix
	end
	local function hide(part: BasePart)
		hidden[part] = true
		part.LocalTransparencyModifier = 1
	end
	local function hideTree(root: Instance)
		for _, p in partsOf(root) do
			hide(p)
		end
	end
	for _, d in plot:GetDescendants() do
		if isReal(d) then
			hideTree(d)
		end
	end
	local watch = plot.DescendantAdded:Connect(function(d: Instance)
		if isReal(d) then
			hideTree(d)
		elseif d:IsA("BasePart") then
			local model = d:FindFirstAncestorOfClass("Model")
			while model and model ~= (plot :: Instance) do
				if isReal(model) then
					hide(d :: BasePart)
					break
				end
				model = model:FindFirstAncestorOfClass("Model")
			end
		end
	end)
	return hidden, function()
		watch:Disconnect()
	end
end

local function fadeOut(model: Model, seconds: number)
	local parts = partsOf(model)
	local was: { [BasePart]: number } = {}
	for _, p in parts do
		was[p] = p.Transparency
	end
	local began = os.clock()
	local conn: RBXScriptConnection? = nil
	conn = RunService.PreRender:Connect(function()
		local u = math.clamp((os.clock() - began) / seconds, 0, 1)
		for _, p in parts do
			p.Transparency = was[p] + (1 - was[p]) * u
		end
		if u >= 1 then
			if conn then
				conn:Disconnect()
			end
			model:Destroy()
		end
	end)
end

-- The build scene on the finish of ghosted build `ghost`.
-- (siteFit) Of the copies in `solid` (one per place the build stands), the box of the one nearest `near`.
local function nearestBox(solid: Model, near: Vector3): (CFrame, Vector3)
	local box, size = solid:GetBoundingBox()
	local bestD = math.huge
	local found = false
	for _, child in solid:GetChildren() do
		if child:IsA("Model") then
			local b, sz = (child :: Model):GetBoundingBox()
			local d = (b.Position - near).Magnitude
			if d < bestD then
				box, size, bestD, found = b, sz, d, true
			end
		end
	end
	if not found then
		return solid:GetBoundingBox()
	end
	return box, size
end

-- (sceneClear) How far along from `from` toward `way` is clear, in studs: invisible parts, hidden ones and everything
-- in `skip` are looked past. Glass counts as solid, so the camera never looks in through a window (Derek, 2026-12-21:
-- "camera angle would be better from inside spa to see").
local function clearFor(from: Vector3, way: Vector3, skip: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local list = table.clone(skip)
	for _ = 1, 10 do
		params.FilterDescendantsInstances = list
		local hit = Workspace:Raycast(from, way, params)
		if hit == nil then
			return way.Magnitude
		end
		local part = hit.Instance
		if
			part:IsA("BasePart")
			and (
				(part :: BasePart).Transparency >= 0.98
				or (part :: BasePart).LocalTransparencyModifier >= 0.9
			)
		then
			table.insert(list, part)
		else
			return (hit.Position - from).Magnitude
		end
	end
	return way.Magnitude
end

local function turned(v: Vector3, degrees: number): Vector3
	local out: Vector3 = CFrame.Angles(0, math.rad(degrees), 0) * v
	return out
end

-- (sceneClear) The way out from the build to shoot from, and the share of `dist` to stand at, so that nothing
-- stands between the camera and the build.
local function clearView(
	focus: Vector3,
	toward: Vector3,
	dist: number,
	skip: { Instance }
): (Vector3, number, number)
	local usable: { number } = {}
	local ways: { Vector3 } = {}
	local inside = clearFor(focus, Vector3.new(0, BuildScene.ROOF_LOOK, 0), skip)
		< BuildScene.ROOF_LOOK
	for i, degrees in BuildScene.VIEW_TURNS do
		local way = turned(toward, degrees)
		local side = Vector3.new(0, 1, 0):Cross(way)
		local offset = way * dist + side * 3 + Vector3.yAxis * (dist * 0.15)
		local reach = offset.Magnitude
		local clear = clearFor(focus, offset * (1 + BuildScene.CUT_BACK), skip)
		ways[i] = way
		usable[i] = if reach > 0 then (clear - BuildScene.VIEW_GAP) / reach else 1
		-- a build under the spa's roof is shot from under the roof too, never from the street through a window
		local at = focus + offset * math.clamp(usable[i], 0.2, 1)
		if
			inside
			and clearFor(at, Vector3.new(0, BuildScene.ROOF_LOOK, 0), skip)
				>= BuildScene.ROOF_LOOK
		then
			usable[i] = -1
		end
		if usable[i] >= 1 then
			break -- the first clear one is taken; no need to look further
		end
	end
	local index, share = BuildScene.pickView(usable)
	return ways[index], share, usable[index] or share
end

-- The scene's own copy of a build: one scenery copy per place it stands, in one Model.
local function solidFrom(id: string, sources: { { asset: Model, at: CFrame } }): Model
	local solid = Instance.new("Model")
	solid.Name = id
	for _, source in sources do
		local copy = sceneryCopy(source.asset, source.at)
		if copy then
			copy.Parent = solid
		end
	end
	return solid
end

-- (scene check, issue 3944) The copy the finish scene of build `id` would play on in the player's plot with `built`
-- built, unparented, or nil for a build with no model of its own. The caller destroys it.
function BuildScene.solidOf(id: string, built: { [string]: boolean }): Model?
	local plot, slot = myPlot()
	if plot == nil or slot == nil then
		return nil
	end
	local sources = sourcesFor(id, plot, slot, built)
	if #sources == 0 then
		return nil
	end
	return solidFrom(id, sources)
end

export type Shot = {
	shot: CFrame, -- where the camera holds
	cutFrom: CFrame, -- where its ease in starts
	focus: Vector3, -- what it looks at
	toward: Vector3, -- the flat way from the build to the camera
	side: Vector3,
	floor: number, -- the build's floor height
	dropH: number, -- studs the pieces fall from
	box: CFrame, -- the box the shot frames: the whole build, or (sceneSure) its copy nearest the player
	size: Vector3,
	easeBack: boolean, -- the way back to the player's camera is clear, so the camera may glide back
}

type Framed = {
	pick: SceneView.Pick,
	box: CFrame,
	size: Vector3,
	focus: Vector3,
	dropH: number,
	floor: number,
}

-- (sceneSure) How a box is framed: the drop height its pieces fall from, no higher than the ceiling over it lets
-- them (a lamp under the ceiling was framed with ten studs of drop above it: the camera stood over the roof), the
-- framing distance for this screen and the point the camera looks at.
local function frameOf(
	box: CFrame,
	size: Vector3,
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	still: boolean?
): (number, number, Vector3, number)
	local floor = box.Position.Y - size.Y / 2
	-- (sceneReal) a thing that is worked on where it stands needs no room for falling pieces over it
	local dropH = if still then BuildScene.REAL_DROP else math.clamp(size.Y + 6, 10, 20)
	-- from a little under the box's top: a lamp's top touches the ceiling, and a ray never meets the part it starts in
	local inset = math.min(0.5, size.Y / 2)
	local top = Vector3.new(box.Position.X, floor + size.Y - inset, box.Position.Z)
	local headroom = clearFor(top, Vector3.new(0, dropH + inset, 0), skip) - inset
	if headroom < dropH then
		dropH = math.max(headroom - BuildScene.HEAD_GAP, 0)
	end
	local aspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
	local dist, lookUp = BuildMoment.dropFrame(size.X, size.Y, size.Z, dropH, fov, aspect)
	return dropH, dist, Vector3.new(box.Position.X, floor + lookUp, box.Position.Z), floor
end

-- The finish scene's shot of a build whose box is `box` and `size`, for a player's camera at `from` on a screen of
-- `viewport` pixels with vertical field of view `fov`. `skip` is looked past: the scene's own copies, the hidden real
-- build, characters. (sceneSure) `nearBox` and `nearSize` are the copy nearest the player of a build that stands in
-- several places, framed when the whole of it has no clear shot; `plot` is searched for scenery rays skip; and the
-- answer is nil when no spot has a clear view (the caller plays no camera scene). BuildScene.viewOf wraps this for
-- playBuild and the scene check (tools/cloudcheck/scenecheck), so what is checked is what plays.
function BuildScene.shotOf(
	box: CFrame,
	size: Vector3,
	from: CFrame,
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	nearBox: CFrame?,
	nearSize: Vector3?,
	plot: Instance?,
	still: boolean?
): Shot?
	local floor = box.Position.Y - size.Y / 2
	local flat = Vector3.new(from.Position.X - box.Position.X, 0, from.Position.Z - box.Position.Z)
	local toward = if flat.Magnitude > 0.5 then flat.Unit else box.LookVector
	if isOn(SceneView.FLAG) then
		local extras = if plot then SceneView.extras(plot, skip) else nil
		local function try(tryBox: CFrame, trySize: Vector3): Framed?
			local away = Vector3.new(
				from.Position.X - tryBox.Position.X,
				0,
				from.Position.Z - tryBox.Position.Z
			)
			local way = if away.Magnitude > 0.5 then away.Unit else toward
			local tubExtras, carried = tubFor(tryBox, trySize, skip)
			local all: { SceneView.Extra }? = extras
			if #tubExtras > 0 then
				local both: { SceneView.Extra } = if extras then table.clone(extras) else {}
				table.move(tubExtras, 1, #tubExtras, #both + 1, both)
				all = both
			end
			-- the pieces fall from over the thing that stands on the build, not from its underside
			local past = skip
			if #carried > 0 then
				past = table.clone(skip)
				table.move(carried, 1, #carried, #past + 1, past)
			end
			local dropH, dist, focus, tryFloor =
				frameOf(tryBox, trySize, viewport, fov, past, still)
			local pick = SceneView.pick({
				box = tryBox,
				size = trySize,
				focus = focus,
				toward = way,
				dist = dist,
				side = 3,
				fov = fov,
				viewport = viewport,
				skip = skip,
				extras = all,
				carried = carried,
			})
			if pick == nil then
				return nil
			end
			return {
				pick = pick,
				box = tryBox,
				size = trySize,
				focus = focus,
				dropH = dropH,
				floor = tryFloor,
			}
		end
		-- the whole build first; a build in several places that has no sure shot of all of it is framed at the
		-- copy nearest the player (three plants across the room, a rinser on every tub)
		local framed = try(box, size)
		if nearBox and nearSize and (framed == nil or not framed.pick.sure) then
			local differs = (nearBox.Position - box.Position).Magnitude > 0.5
				or (nearSize - size).Magnitude > 0.5
			local near = if differs then try(nearBox, nearSize) else nil
			if near and (framed == nil or near.pick.sure or near.pick.seen > framed.pick.seen) then
				framed = near
			end
		end
		if framed == nil then
			return nil
		end
		local pick = framed.pick
		local shot = CFrame.lookAt(pick.eye, framed.focus)
		-- the ease in starts a little further out, only where that is in the open too
		local back = framed.focus + (pick.eye - framed.focus) * (1 + BuildScene.CUT_BACK)
		local cutFrom = shot
		if
			SceneView.room(back, SceneView.ROOM, skip, extras)
			and SceneView.clear(pick.eye, back - pick.eye, skip, extras)
		then
			cutFrom = CFrame.lookAt(back, framed.focus)
		end
		return {
			shot = shot,
			cutFrom = cutFrom,
			focus = framed.focus,
			toward = pick.toward,
			side = Vector3.new(0, 1, 0):Cross(pick.toward),
			floor = framed.floor,
			dropH = framed.dropH,
			box = framed.box,
			size = framed.size,
			easeBack = SceneView.clear(pick.eye, from.Position - pick.eye, skip, extras),
		}
	end
	local side = Vector3.new(0, 1, 0):Cross(toward)
	local dropH = math.clamp(size.Y + 6, 10, 20)
	local aspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
	local dist, lookUp = BuildMoment.dropFrame(size.X, size.Y, size.Z, dropH, fov, aspect)
	local focus = Vector3.new(box.Position.X, floor + lookUp, box.Position.Z)
	local shotOut, cutOut = 1, 1 + BuildScene.CUT_BACK
	if isOn(BuildScene.CLEAR_FLAG) then
		local way, share, room = clearView(focus, toward, dist, skip)
		toward = way
		side = Vector3.new(0, 1, 0):Cross(toward)
		shotOut = share
		cutOut = math.clamp(room, share, 1 + BuildScene.CUT_BACK) -- the ease in starts no further out than is clear
	end
	local offset = toward * dist + side * 3 + Vector3.yAxis * (dist * 0.15)
	return {
		shot = CFrame.lookAt(focus + offset * shotOut, focus),
		cutFrom = CFrame.lookAt(focus + offset * cutOut, focus),
		focus = focus,
		toward = toward,
		side = side,
		floor = floor,
		dropH = dropH,
		box = box,
		size = size,
		easeBack = true,
	}
end

-- The shot of the scene's own copy `solid` (solidFrom, BuildScene.solidOf), with its copy nearest the player as the
-- second choice. playBuild and the scene check both call this.
function BuildScene.viewOf(
	solid: Model,
	from: CFrame,
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	plot: Instance?
): Shot?
	local box, size = solid:GetBoundingBox()
	local nearBox, nearSize = nearestBox(solid, from.Position)
	return BuildScene.shotOf(box, size, from, viewport, fov, skip, nearBox, nearSize, plot)
end

-- (sceneReal) The shot of a real thing a build is finished at (BuildScene.subjectOf): framed close, with no room
-- for falling pieces. nil when no spot has a clear view. playBuild and the scene check both call this.
function BuildScene.subjectShot(
	subject: Subject,
	from: CFrame,
	viewport: Vector2,
	fov: number,
	skip: { Instance },
	plot: Instance?
): Shot?
	local parts = subject.parts
	if parts == nil then
		return BuildScene.shotOf(
			subject.box,
			subject.size,
			from,
			viewport,
			fov,
			skip,
			nil,
			nil,
			plot,
			true
		)
	end
	-- (wallpaperOn) one stretch of it: the nearest the player with a clear view
	local order = table.clone(parts)
	table.sort(order, function(a: Section, b: Section)
		return (a.box.Position - from.Position).Magnitude
			< (b.box.Position - from.Position).Magnitude
	end)
	for i = 1, math.min(#order, BuildScene.WALL_TRIES) do
		local shot = BuildScene.shotOf(
			order[i].box,
			order[i].size,
			from,
			viewport,
			fov,
			skip,
			nil,
			nil,
			plot,
			true
		)
		if shot then
			return shot
		end
	end
	return nil
end

-- (doorOpens, issue 4299) A copy of the back door with its building site, standing where `door` stands, ready to come
-- down. Made from Assets and not from `door`: the server may have drawn the open doorway already. nil without the
-- models: the scene then plays with dust and the pill only, and still nothing goes up.
local function openingFor(door: Model, parent: Instance, toward: Vector3): BuildOpen.Opening?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local ExpansionRules = shared("ExpansionRules")
	-- (buildInstant) the plain shut door the player just bought: there is no building site to take down
	local plain = allNow()
	local site = if assets
		then assets:FindFirstChild(
			if plain then ExpansionRules.LOCKED_ASSET else shared("HotelRules").DOOR_BUILDING_ASSET
		)
		else nil
	local open = if assets then assets:FindFirstChild(ExpansionRules.OPEN_ASSET) else nil
	if not (site and site:IsA("Model") and open and open:IsA("Model")) then
		return nil
	end
	local copy = sceneryCopy(site :: Model, door:GetPivot())
	if copy == nil then
		return nil
	end
	if plain then
		for _, child in copy:GetChildren() do
			if
				string.sub(child.Name, -#ExpansionRules.SITE_SUFFIX) == ExpansionRules.SITE_SUFFIX
			then
				child:Destroy()
			end
		end
	end
	local opening = BuildOpen.make(copy, open :: Model, toward)
	if opening == nil then
		copy:Destroy()
		return nil
	end
	copy.Name = "Site"
	copy.Parent = parent
	return opening
end

-- (finishShow, issue 4142) The finish with no camera scene, for a build that is finished at a real thing: the thing
-- sparkles, glows and says what it now gives, with a thud. Played when the scene cannot be (Reduced Motion, a wash in
-- progress, another scene playing, no clear camera spot), so the build the player waited for never ends with nothing.
-- A finish tapped during a wash waits for the wash to end: nothing plays over the minigame.
local function calmFinish(id: string)
	task.spawn(function()
		local limit = os.clock() + BuildScene.WASH_WAIT
		while BuildMoment.inWash() and os.clock() < limit do
			task.wait(0.25)
		end
		if BuildMoment.inWash() then
			return
		end
		local subject = BuildScene.subjectOf(id)
		local opened = os.clock() + BuildScene.LATE_WAIT
		while subject and subject.opens and not subject.stands and os.clock() < opened do
			-- (doorOpens) the finish arrives before the server's open doorway: that is the one that glows
			task.wait(0.1)
			subject = BuildScene.subjectOf(id)
		end
		if subject == nil then
			return
		end
		local box, size = subject.box, subject.size
		local onWall = subject.parts ~= nil
		Effects.burst(
			BuildScene.SPARKLE,
			if onWall then box.Position else box.Position + Vector3.yAxis * (size.Y / 2 + 0.6)
		)
		if subject.model then
			Effects.glow(subject.model, 1.2)
			local sounding = subject.model:FindFirstChildWhichIsA("BasePart", true)
			if sounding then
				BuildMoment.audioPlay(BuildScene.THUD, sounding)
			end
		end
		if subject.icon and subject.gain then
			local up = if size.Y > 6 then size.Y * 0.2 else size.Y / 2 + 1.6
			GainPop.show(
				box.Position + Vector3.yAxis * up,
				subject.icon,
				subject.gain,
				sceneFolder()
			)
		end
	end)
end

local function playBuild(ghost: Ghost)
	local camera = cameraFree()
	if camera == nil then
		return
	end
	local player = Players.LocalPlayer
	playing = true
	playingId = ghost.id
	BuildMoment.setBusy(true)
	owned[ghost.id] = os.clock()
	local restore = grabCamera(camera)
	windowsClosed()
	controlHold(true)

	local folder = Instance.new("Folder")
	folder.Name = `Scene_{ghost.id}`
	folder.Parent = sceneFolder()
	local solid = solidFrom(ghost.id, ghost.sources)
	solid.Parent = folder
	local box, size = solid:GetBoundingBox()
	-- (sceneReal) no copy: the scene plays on a real thing, looked up now (the wash tub is rebuilt between cats)
	local subject: Subject? = if ghost.real then BuildScene.subjectOf(ghost.id) else nil
	if subject then
		box, size = subject.box, subject.size
	end
	-- (finishShow) the real thing drops in: a copy of it falls piece by piece, lighting up as each lands, while the
	-- real one is hidden (from the moment the camera has its spot, further down)
	-- (finishEvery, issue 4159) so does every other real thing with a model (the back door, the tub for the hose),
	-- and every build's landed pieces light up, not only a tub's
	local every = isOn(BuildScene.EVERY_FLAG)
	local dropsIn: Model? = nil
	if
		subject
		and subject.model
		and not subject.opens
		and (subject.drops or (every and subject.parts == nil and isOn(BuildScene.SHOW_FLAG)))
	then
		local copy = standIn(subject.model)
		if copy then
			copy.Parent = solid
			dropsIn = subject.model
		end
	end
	local veils: { [Model]: () -> () } = {}
	local lookedAt = 0
	local landedHolder: Model? = nil
	local lit: Highlight? = nil
	local parts = partsOf(solid)
	local clean = isOn(BuildScene.CLEAN_FLAG)
	if clean then
		-- (dropClean) layer by layer, each from one end of the build to the other
		local points: { Vector3 } = {}
		for _, p in parts do
			table.insert(points, p.Position)
		end
		local _, span = BuildScene.boxAround(points)
		local alongX = span == nil or span.X >= span.Z
		table.sort(parts, function(a: BasePart, b: BasePart)
			return BuildScene.comesBefore(a.Position, b.Position, alongX)
		end)
	else
		table.sort(parts, function(a: BasePart, b: BasePart)
			return a.Position.Y < b.Position.Y
		end)
	end
	local origin: { [BasePart]: CFrame } = {}
	for _, p in parts do
		origin[p] = p.CFrame
		p.LocalTransparencyModifier = 1
	end
	local pieces = BuildMoment.groups(#parts)
	local n = #pieces
	local landed: { boolean } = {}
	local landedCount = 0
	local hidden, stopHide = hideReal(ghost.id, ghost.plot)

	local from = restore.from
	local skip: { Instance } = { folder, sceneFolder() }
	for part in hidden do
		table.insert(skip, part)
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	local fx = Workspace:FindFirstChild(BuilderRounds.FOLDER_NAME)
	if fx then
		table.insert(skip, fx)
	end
	local found = if subject
		then BuildScene.subjectShot(
			subject,
			from,
			camera.ViewportSize,
			camera.FieldOfView,
			skip,
			ghost.plot
		)
		elseif ghost.real then nil -- the real thing is gone: no scene
		else BuildScene.viewOf(
			solid,
			from,
			camera.ViewportSize,
			camera.FieldOfView,
			skip,
			ghost.plot
		)
	if found == nil then
		-- (sceneSure) no spot with a clear view: no camera scene at all, the build just appears (BuildCheer's glow
		-- still plays). Never a wall.
		stopHide()
		for part in hidden do
			if part.Parent then
				part.LocalTransparencyModifier = 0
			end
		end
		folder:Destroy()
		dropGhost(ghost.id)
		controlHold(false)
		playing = false
		BuildMoment.setBusy(false)
		if ghost.real and isOn(BuildScene.SHOW_FLAG) then
			calmFinish(ghost.id)
		end
		return
	end
	local view: Shot = found
	if subject and subject.parts then
		box, size = view.box, view.size -- (wallpaperOn) the stretch of wall the shot frames is where it all plays
	end
	local dropH = view.dropH
	local toward, side = view.toward, view.side
	-- (dropClean) where every piece comes in from: straight down, or with no room above also from the camera's side
	local inFrom = if clean then BuildScene.comesFrom(dropH, toward) else Vector3.new(0, dropH, 0)
	local shot, cutFrom = view.shot, view.cutFrom
	-- (siteFit) the builder works at the copy nearest the camera
	local workBox, workSize = box, size
	if isOn(BuildScene.FIT_FLAG) and subject == nil then
		workBox, workSize = nearestBox(solid, from.Position)
	end
	if isOn(SceneView.FLAG) and (view.box.Position - box.Position).Magnitude > 0.5 then
		workBox, workSize = view.box, view.size -- (sceneSure) the copy the camera frames is the one he works at
	end
	local workFloor = workBox.Position.Y - workSize.Y / 2
	-- (doorOpens) the closed door and its site, to come down and swing open
	local opening: BuildOpen.Opening? = nil
	if subject and subject.opens and subject.model then
		opening = openingFor(subject.model, folder, toward)
	end
	local builderOut = select(1, BuildMoment.standOff(workSize.X, workSize.Y, workSize.Z))
	local stand = Vector3.new(workBox.Position.X, workFloor, workBox.Position.Z)
		+ toward * builderOut
		+ side * 1.5
	local facing = Vector3.new(workBox.Position.X, workFloor, workBox.Position.Z)
	local builder, borrowedAt =
		BuildMoment.borrow(ghost.plot, CFrame.lookAt(stand, facing), ghost.id)
	if builder and borrowedAt == nil then
		builder.Parent = folder
	end
	local spots: { Vector3 } = BuildMoment.roundSpots(workBox, workSize, shot.Position)
	if #spots == 0 then
		spots = { stand }
	end
	-- (sceneWalk, builderGround) his walk, planned once
	local legs: { Leg }? = nil
	local lift = 0
	local ground = isOn(BuildScene.GROUND_FLAG)
	local turn: CFrame? = nil
	if builder and isOn(BuildScene.WALK_FLAG) then
		local stops = BuilderRounds.spots(workBox.Position, workSize, shot.Position)
		local ignore: { Instance? } = { folder, sceneFolder(), builder }
		if ground then
			for i, stop in stops do
				local y = BuilderRounds.groundAt(stop, ignore)
				if y then
					stops[i] = Vector3.new(stop.X, y, stop.Z)
				end
			end
		end
		stops = BuilderRounds.clearOf(stops, ignore)
		if isOn(BuildScene.CLEAR_FLAG) then
			-- (sceneClear) no spot past a wall from the build (outside the spa, in the wall): Derek, 2026-12-21,
			-- "builder not standing in wall outside"
			local skip: { Instance } = { folder, sceneFolder(), builder }
			for part in hidden do
				table.insert(skip, part)
			end
			local middle =
				Vector3.new(workBox.Position.X, workFloor + BuildScene.WAIST, workBox.Position.Z)
			local kept: { Vector3 } = {}
			for _, stop in stops do
				local way = stop + Vector3.yAxis * BuildScene.WAIST - middle
				if way.Magnitude < 0.05 or clearFor(middle, way, skip) >= way.Magnitude - 0.05 then
					table.insert(kept, stop)
				end
			end
			if #kept > 0 then
				stops = kept
			end
		end
		if #stops == 0 then
			stops = { stand }
		end
		local boxCf, boxSize = builder:GetBoundingBox()
		lift = builder:GetPivot().Position.Y - (boxCf.Position.Y - boxSize.Y / 2)
		local start = if borrowedAt then borrowedAt.Position - Vector3.yAxis * lift else nil
		legs = BuildScene.route(
			start,
			stops,
			BuildScene.IN + BuildScene.HOLD_GHOST,
			BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.WORK
		)
		turn = (if borrowedAt then borrowedAt else builder:GetPivot()).Rotation
	end
	local lastT = 0
	-- (buildInstant) no site comes down first, so the door swings sooner
	local doorEarly = if allNow() then BuildOpen.SWING_AT - BuildScene.DOOR_AT else 0

	local began = os.clock()
	local clock = sceneClock()
	local sparkled = false
	local glowed = false
	local ended = false
	local connection: RBXScriptConnection? = nil
	local tap: RBXScriptConnection? = nil
	local respawn: RBXScriptConnection? = nil
	local function finish()
		if ended then
			return
		end
		ended = true
		for _, c in { connection, tap, respawn } do
			if c then
				c:Disconnect()
			end
		end
		stopHide()
		local realSeen = false
		for part in hidden do
			if part.Parent then
				part.LocalTransparencyModifier = 0
				realSeen = true
			end
		end
		for _, unveil in veils do
			unveil()
		end
		if lit then
			lit:Destroy()
		end
		BuildMoment.giveBack(builder, borrowedAt ~= nil)
		for _, p in parts do
			if p.Parent then
				p.LocalTransparencyModifier = 0
				p.CFrame = origin[p]
			end
		end
		dropGhost(ghost.id)
		if realSeen or subject ~= nil then
			folder:Destroy()
		else
			-- (spaTidy's tubs) the plot draws no model here: the scene's copy stands in a moment, then fades
			if builder and builder.Parent == folder then
				builder:Destroy()
			end
			task.delay(0.6, function()
				if solid.Parent then
					fadeOut(solid, 0.6)
				end
				task.delay(0.8, function()
					folder:Destroy()
				end)
			end)
		end
		giveCamera(restore)
		controlHold(false)
		playing = false
		BuildMoment.setBusy(false)
	end
	tap = skipOn(began, finish)
	respawn = player.CharacterAdded:Connect(finish)
	local ghostParts = ghost.parts
	local puffed: { boolean } = {}
	local function step()
		local t = clock()
		local beat = BuildScene.at(t)
		local cam = Workspace.CurrentCamera
		if beat.done or cam == nil or BuildMoment.inWash() then
			finish()
			return
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		-- (sceneSure) with a wall between the shot and the player's own camera the view holds and cuts back at the
		-- end, never glides through the wall
		cam.CFrame = if beat.camOut > 0
			then (if view.easeBack then shot:Lerp(restore.from, beat.camOut) else shot)
			else cutFrom:Lerp(shot, beat.camIn)
		for j = 1, n do
			local p, bounce = BuildScene.pieceFall(t, j, n)
			if p > 0 then
				local span = pieces[j]
				local off = if p < 1 then inFrom * (1 - p * p) else Vector3.new(0, bounce, 0)
				for k = span[1], span[2] do
					local part = parts[k]
					if part.Parent then
						part.LocalTransparencyModifier = 0
						part.CFrame = origin[part] + off
					end
				end
				if p >= 1 and not landed[j] then
					landed[j] = true
					landedCount += 1
					local first = parts[span[1]]
					local land = origin[first].Position - Vector3.yAxis * (first.Size.Y / 2)
					Effects.burst(BuildScene.DUST, land)
					BuildMoment.audioPlay(BuildScene.THUD, first)
					local holder: Model? = landedHolder
					if holder then
						-- (finishShow) the landed pieces light up, a step brighter with each landing
						for k = span[1], span[2] do
							if parts[k].Parent then
								parts[k].Parent = holder
							end
						end
						if lit == nil then
							lit = Effects.highlight(
								holder,
								Color3.fromRGB(255, 250, 235),
								Color3.fromRGB(255, 255, 255)
							)
						end
					end
				end
			end
		end
		local opens: BuildOpen.Opening? = opening
		if opens then
			if
				doorEarly > 0
				and not puffed[1]
				and t >= BuildScene.IN + BuildScene.HOLD_GHOST + BuildScene.DOOR_AT
			then
				-- (buildInstant) no site lands with dust and thuds: the door itself comes loose with one
				puffed[1] = true
				Effects.burst(
					BuildScene.DUST,
					Vector3.new(box.Position.X, workFloor, box.Position.Z) + toward
				)
				local sounding = subject
					and subject.model
					and subject.model:FindFirstChildWhichIsA("BasePart", true)
				if sounding then
					BuildMoment.audioPlay(BuildScene.THUD, sounding)
				end
			end
			opens.step(
				t - BuildScene.IN - BuildScene.HOLD_GHOST + doorEarly,
				function(at: Vector3, part: BasePart)
					Effects.burst(BuildScene.DUST, at)
					BuildMoment.audioPlay(BuildScene.THUD, part)
				end
			)
			if t - lookedAt >= BuildScene.LOOK_AGAIN then
				-- the server's closed door stays hidden under the copy; its open doorway shows as soon as it stands
				lookedAt = t
				local again = BuildScene.subjectOf(ghost.id)
				local model = if again then again.model else nil
				if again and model then
					if again.stands then
						opens.frameGone()
					elseif veils[model] == nil then
						veils[model] = veilReal(model)
					end
				end
			end
		end
		if dropsIn and every and t - lookedAt >= BuildScene.LOOK_AGAIN then
			-- (finishEvery) the server draws a door that opened as a new model while the scene plays: it stays
			-- hidden under the dropping copy too, and is the one shown at the end
			lookedAt = t
			local again = BuildScene.subjectOf(ghost.id)
			local model = if again then again.model else nil
			if model and veils[model] == nil then
				veils[model] = veilReal(model)
			end
		end
		local light: Highlight? = lit
		if light then
			local fill, outline = BuildScene.litAt(landedCount, n, beat.camOut)
			light.FillTransparency = fill
			light.OutlineTransparency = outline
		end
		if subject and dropsIn == nil and opening == nil then
			-- (sceneReal) nothing falls in: a dust puff and a thud between the builder and the thing he works at,
			-- on the beats the pieces would have landed
			for j = 1, BuildScene.REAL_PUFFS do
				if not puffed[j] and BuildScene.pieceFall(t, j, BuildScene.REAL_PUFFS) >= 1 then
					puffed[j] = true
					local base = Vector3.new(box.Position.X, workFloor, box.Position.Z)
					local who: Model? = builder
					local by = if who then who:GetPivot().Position else stand
					local at = base:Lerp(Vector3.new(by.X, workFloor, by.Z), 0.6)
					Effects.burst(BuildScene.DUST, at)
					local sounding = if subject.model
						then subject.model:FindFirstChildWhichIsA("BasePart", true)
						else nil
					if sounding then
						BuildMoment.audioPlay(BuildScene.THUD, sounding)
					end
				end
			end
		end
		local see = BuildScene.ghostFade(landedCount, n)
		for _, gp in ghostParts do
			if gp.Parent and gp.Transparency < see then
				gp.Transparency = see
			end
		end
		local dt = math.max(t - lastT, 0)
		lastT = t
		if builder and legs then
			-- (sceneWalk) he walks at a walking pace, facing the way he goes, and turns to the build to work
			local feet, walking, heading = BuildScene.routeAt(legs, t)
			local y = if ground or borrowedAt == nil
				then feet.Y + (if ground then lift else 0)
				else (borrowedAt :: CFrame).Position.Y
			local at = Vector3.new(feet.X, y, feet.Z)
			local look = if walking and heading.Magnitude > 0.05
				then heading.Unit
				else Vector3.new(facing.X - at.X, 0, facing.Z - at.Z)
			local want = if look.Magnitude > 0.05
				then CFrame.lookAt(Vector3.zero, look.Unit)
				else (turn or CFrame.identity)
			local now = (turn or want):Lerp(want, 1 - math.exp(-BuildScene.TURN * dt))
			turn = now
			builder:PivotTo(CFrame.new(at) * now)
			-- (doorOpens) he puts the hammer down when the door starts to open
			local hammer = beat.working
				and not walking
				and (
					opening == nil
					or t < BuildScene.IN + BuildScene.HOLD_GHOST + BuildOpen.SWING_AT
				)
			if (builder:GetAttribute("Building") == true) ~= hammer then
				builder:SetAttribute("Building", hammer)
			end
		elseif builder then
			local count = #spots
			local per = BuildScene.WORK / count
			local into = math.max(t - BuildScene.IN - BuildScene.HOLD_GHOST, 0)
			local index = math.clamp(math.floor(into / per) + 1, 1, count)
			local walkFor = math.min(0.35, per * 0.4)
			local inSide = into - (index - 1) * per
			local walk = if index == 1 then 1 else smooth(inSide / walkFor)
			local here: Vector3 = spots[index]
			local before: Vector3 = spots[math.max(index - 1, 1)]
			local at = before:Lerp(here, walk)
			if index == 3 and count >= 3 then
				-- flank to flank goes back round the near side, never across the build
				local front: Vector3 = spots[1]
				at = if walk < 0.5
					then before:Lerp(front, walk * 2)
					else front:Lerp(here, (walk - 0.5) * 2)
			end
			local there = BuildMoment.place(builder, borrowedAt, CFrame.lookAt(at, facing), t)
			local hammer = beat.working and there and (index == 1 or inSide >= walkFor)
			if (builder:GetAttribute("Building") == true) ~= hammer then
				builder:SetAttribute("Building", hammer)
			end
		end
		if beat.finishing and not sparkled then
			sparkled = true
			-- (wallpaperOn) a wall's top is the ceiling: its sparkles play on it, a little off the wall
			local onWall = subject ~= nil and subject.parts ~= nil
			Effects.burst(
				BuildScene.SPARKLE,
				if onWall
					then box.Position + Vector3.yAxis * (size.Y * 0.3) + toward
					else box.Position + Vector3.yAxis * (size.Y / 2 + 0.6)
			)
			if subject == nil then
				if lit == nil then
					Effects.glow(solid, 1.2) -- (finishEvery) pieces that lit up as they landed are lit already
				end
			else
				-- (sceneReal) the real thing glows and says what it now gives, as a picture and a short word. It is
				-- looked up again: the server draws a door that opened, or a new tub, as a new model
				local now = BuildScene.subjectOf(ghost.id) or subject
				if now.model and dropsIn == nil then
					Effects.glow(now.model, 1.2) -- (finishShow) a thing that dropped in is lit already
				end
				if subject.icon and subject.gain then
					-- over a thing a child can see over, inside the top of a tall one (a door)
					local up = if size.Y > 6 then size.Y * 0.2 else size.Y / 2 + 1.6
					GainPop.show(
						box.Position + Vector3.yAxis * up,
						subject.icon,
						subject.gain,
						sceneFolder()
					)
				end
			end
		end
		if beat.finishing and not glowed and t >= BuildScene.total() - BuildScene.OUT - 0.3 then
			glowed = true
			local onWall = subject ~= nil and subject.parts ~= nil
			Effects.burst(
				BuildScene.SPARKLE,
				if onWall
					then box.Position + toward
					else box.Position + Vector3.yAxis * (size.Y / 2 + 1.4)
			)
		end
	end
	if dropsIn or (every and n > 0) then
		-- the pieces that have landed, under one light (inside `solid`, so they fade and go with it)
		local holder = Instance.new("Model")
		holder.Name = "Landed"
		holder.Parent = solid
		landedHolder = holder
	end
	if opening and subject and subject.model and not subject.stands then
		veils[subject.model] = veilReal(subject.model) -- (doorOpens) hidden only now, as below
	end
	if dropsIn then
		-- (finishShow) hidden only now, with the scene about to run: whatever stops the scene from here on ends in
		-- `finish`, which shows the real thing again
		veils[dropsIn] = veilReal(dropsIn)
	end
	connection = RunService.PreRender:Connect(function()
		local ok = xpcall(step, function(err: unknown)
			warn(`[BuildScene] {err}`)
		end)
		if not ok then
			finish()
		end
	end)
end

-- The top show pieces (no show piece above them) in `plot`, by name, for tier `tier`: (gained, lost).
local function levelInstances(plot: Model, tier: number): ({ Instance }, { Instance })
	local tops: { Instance } = {}
	local names: { string } = {}
	for _, d in plot:GetDescendants() do
		if string.find(d.Name, "_Show_Tier", 1, true) then
			local parent = d.Parent
			local nested = false
			while parent and parent ~= (plot :: Instance) do
				if string.find(parent.Name, "_Show_Tier", 1, true) then
					nested = true
					break
				end
				parent = parent.Parent
			end
			if not nested then
				table.insert(tops, d)
				table.insert(names, d.Name)
			end
		end
	end
	local gainedNames, lostNames = BuildScene.levelPieces(names, tier)
	local gainSet: { [string]: boolean } = {}
	local loseSet: { [string]: boolean } = {}
	for _, name in gainedNames do
		gainSet[name] = true
	end
	for _, name in lostNames do
		loseSet[name] = true
	end
	local gained: { Instance } = {}
	local lost: { Instance } = {}
	for _, d in tops do
		if gainSet[d.Name] then
			table.insert(gained, d)
		elseif loseSet[d.Name] then
			table.insert(lost, d)
		end
	end
	return gained, lost
end

-- Reduced Motion's level up: no camera, the new pieces get the outline only.
local function levelCalm(tier: number)
	local plot = myPlot()
	if plot == nil then
		return
	end
	task.delay(BuildScene.LEVEL_WAIT, function()
		local gained = levelInstances(plot, tier)
		local shown = 0
		for _, piece in gained do
			if piece:IsA("Model") and shown < 3 then
				shown += 1
				Effects.glow(piece :: Model, 1.4)
			end
		end
	end)
end

export type LevelShot = {
	eye: Vector3, -- where the camera stands as the scene opens
	look: Vector3, -- what it looks at: over the door, a little under the middle of the front
	front: Vector3, -- the flat way out of the spa's front
	door: CFrame,
	width: number, -- the front as it is framed
	height: number,
	box: CFrame, -- the front as a box: what must be in sight
	size: Vector3,
	push: number, -- the share of the distance the camera pushes in over the scene
	pull: number, -- studs behind `eye` the cut starts from
	easeBack: boolean, -- the way back to the player's camera is clear
}

-- The Spa Level scene's shot of `plot` (slot `slot`) for a player's camera at `from`: the street in front of the
-- spa's door, looking at the whole front. (sceneSure) The spot is tested as a build's is (SceneView.pick: room round
-- the camera, a clear screen, the spa's whole box in sight), tried straight on first and then turned along the
-- street, higher and nearer; nil when no spot has a clear view. playLevel and the scene check both call this.
function BuildScene.levelShot(
	plot: Model,
	slot: number,
	from: CFrame,
	viewport: Vector2,
	fov: number,
	skip: { Instance }
): LevelShot?
	local SpaLayout = shared("SpaLayout")
	local door: CFrame = SpaLayout.slotSpot(SpaLayout.DOOR_SPOT, slot)
	local opening: CFrame = SpaLayout.slotSpot("SpotOpening", slot)
	local pivot = plot:GetPivot()
	local out =
		Vector3.new(opening.Position.X - pivot.Position.X, 0, opening.Position.Z - pivot.Position.Z)
	local front = if out.Magnitude > 1 then out.Unit else -pivot.LookVector
	local extents = plot:GetExtentsSize()
	local across = math.abs(front.X) * extents.Z + math.abs(front.Z) * extents.X
	local width = math.clamp(across * 0.8, 30, 90)
	local height = 22
	local aspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
	local dist = BuildScene.levelFrame(width, height, fov, aspect)
	local look = Vector3.new(door.Position.X, door.Position.Y + height * 0.45, door.Position.Z)
	local middle = Vector3.new(door.Position.X, door.Position.Y + height / 2, door.Position.Z)
	local box = CFrame.lookAt(middle, middle + front)
	local size = Vector3.new(width, height, BuildScene.LEVEL_DEPTH)
	if not isOn(SceneView.FLAG) then
		return {
			box = box,
			size = size,
			eye = look + front * dist + Vector3.yAxis * (dist * 0.22),
			look = look,
			front = front,
			door = door,
			width = width,
			height = height,
			push = BuildScene.LEVEL_PUSH,
			pull = 6,
			easeBack = true,
		}
	end
	local extras = SceneView.extras(plot, skip)
	local pick = SceneView.pick({
		box = box,
		size = size,
		focus = look,
		toward = front,
		dist = dist,
		side = 0,
		fov = fov,
		viewport = viewport,
		skip = skip,
		extras = extras,
		turns = BuildScene.LEVEL_TURNS,
		steps = {
			{ out = 1, up = 0.22 },
			{ out = 1, up = 0.35 },
			{ out = 0.85, up = 0.22 },
			{ out = 0.85, up = 0.35 },
			{ out = 0.7, up = 0.22 },
			{ out = 0.7, up = 0.4 },
			{ out = 0.7, up = 0.55 },
		},
	})
	if pick == nil then
		return nil
	end
	local eye = pick.eye
	-- the push in and the cut's start only where they are in the open too
	local pushed = look + (eye - look) * (1 - BuildScene.LEVEL_PUSH)
	local pushOk = SceneView.room(pushed, SceneView.ROOM, skip, extras)
		and SceneView.clear(eye, pushed - eye, skip, extras)
	local back = eye + (eye - look).Unit * 6
	local pullOk = SceneView.room(back, SceneView.ROOM, skip, extras)
		and SceneView.clear(eye, back - eye, skip, extras)
	return {
		eye = eye,
		look = look,
		front = front,
		door = door,
		width = width,
		height = height,
		box = box,
		size = size,
		push = if pushOk then BuildScene.LEVEL_PUSH else 0,
		pull = if pullOk then 6 else 0,
		easeBack = SceneView.clear(eye, from.Position - eye, skip, extras),
	}
end

-- The Spa Level scene for the spa reaching `tier`.
local function playLevel(tier: number)
	local plot, slot = myPlot()
	local camera = cameraFree()
	if plot == nil or slot == nil or camera == nil then
		return
	end
	local player = Players.LocalPlayer
	playing = true
	BuildMoment.setBusy(true)
	local restore = grabCamera(camera)
	windowsClosed()
	controlHold(true)

	local folder = Instance.new("Folder")
	folder.Name = `Scene_SpaTier{tier}`
	folder.Parent = sceneFolder()

	-- the front this level replaces: copies lift away (the server takes the real pieces out at once)
	local gainedNow, lostNow = levelInstances(plot, tier)
	local lifting: { { part: BasePart, from: CFrame, was: number } } = {}
	for _, old in lostNow do
		local was = old.Archivable
		old.Archivable = true
		local ok, made = pcall(function(): Instance
			return old:Clone()
		end)
		old.Archivable = was
		if ok and made then
			for _, p in partsOf(made) do
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				table.insert(lifting, { part = p, from = p.CFrame, was = p.Transparency })
			end
			made.Parent = folder
		end
	end

	-- the new pieces: those already in, and those the server puts back in the next moments
	type Piece = { part: BasePart, origin: CFrame, collide: boolean }
	local newParts: { Piece } = {}
	local seen: { [BasePart]: boolean } = {}
	local groups: { { Piece } } = {}
	local grouped = false
	local roots: { Model } = {} -- the new pieces that are Models, for the warm outline
	local function take(root: Instance)
		if root:IsA("Model") and #roots < 3 then
			table.insert(roots, root :: Model)
		end
		for _, p in partsOf(root) do
			if not seen[p] then
				seen[p] = true
				p.LocalTransparencyModifier = 1
				if p.Anchored then
					local piece: Piece = { part = p, origin = p.CFrame, collide = p.CanCollide }
					table.insert(newParts, piece)
					p.CanCollide = false
					if grouped then
						-- a piece the server put back late falls with the last group
						if #groups == 0 then
							groups[1] = {}
						end
						table.insert(groups[#groups], piece)
					end
				end
			end
		end
	end
	for _, piece in gainedNow do
		take(piece)
	end
	local marker = `_Show_Tier{tier}_`
	local watch: RBXScriptConnection? = plot.DescendantAdded:Connect(function(d: Instance)
		local node: Instance? = d
		while node and node ~= (plot :: Instance) do
			if string.find(node.Name, marker, 1, true) then
				take(node)
				return
			end
			node = node.Parent
		end
	end)
	local function groupUp()
		grouped = true
		table.sort(newParts, function(a: Piece, b: Piece)
			return a.origin.Position.Y < b.origin.Position.Y
		end)
		local spans = BuildMoment.groups(#newParts)
		local count = math.min(#spans, BuildScene.LEVEL_GROUPS)
		for j = 1, count do
			groups[j] = {}
		end
		for index, piece in newParts do
			local j = math.clamp(
				math.floor((index - 1) * count / math.max(#newParts, 1)) + 1,
				1,
				math.max(count, 1)
			)
			if count > 0 then
				table.insert(groups[j], piece)
			end
		end
	end

	-- framing: the street in front of the spa's door, looking at the whole front
	local skip: { Instance } = { folder, sceneFolder() }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	local level = BuildScene.levelShot(
		plot,
		slot,
		restore.from,
		camera.ViewportSize,
		camera.FieldOfView,
		skip
	)
	if level == nil then
		-- (sceneSure) no spot on the street with a clear view of the front: no camera scene, the outline only
		if watch then
			watch:Disconnect()
		end
		for _, piece in newParts do
			if piece.part.Parent then
				piece.part.LocalTransparencyModifier = 0
				piece.part.CanCollide = piece.collide
			end
		end
		folder:Destroy()
		controlHold(false)
		playing = false
		BuildMoment.setBusy(false)
		levelCalm(tier)
		return
	end
	local view: LevelShot = level
	local door, front, look = view.door, view.front, view.look
	local width, height = view.width, view.height
	local function shotAt(push: number): CFrame
		return CFrame.lookAt(look + (view.eye - look) * (1 - view.push * push), look)
	end
	local sideways = Vector3.new(0, 1, 0):Cross(front)

	local began = os.clock()
	local clock = sceneClock()
	local ended = false
	local sparkled = 0
	local roofed = false
	local glowed = false
	local landed: { boolean } = {}
	local connection: RBXScriptConnection? = nil
	local tap: RBXScriptConnection? = nil
	local respawn: RBXScriptConnection? = nil
	local function finish()
		if ended then
			return
		end
		ended = true
		for _, c in { connection, tap, respawn, watch } do
			if c then
				c:Disconnect()
			end
		end
		for _, piece in newParts do
			if piece.part.Parent then
				piece.part.LocalTransparencyModifier = 0
				piece.part.CFrame = piece.origin
				piece.part.CanCollide = piece.collide
			end
		end
		folder:Destroy()
		giveCamera(restore)
		controlHold(false)
		playing = false
		BuildMoment.setBusy(false)
	end
	tap = skipOn(began, finish)
	respawn = player.CharacterAdded:Connect(finish)
	local function step()
		local t = clock()
		local beat = BuildScene.levelAt(t)
		local cam = Workspace.CurrentCamera
		if beat.done or cam == nil or BuildMoment.inWash() then
			finish()
			return
		end
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local shot = shotAt(beat.push)
		cam.CFrame = if beat.camOut > 0
			then (if view.easeBack then shot:Lerp(restore.from, beat.camOut) else shot)
			else shotAt(0):Lerp(shot, beat.camIn) * CFrame.new(
				0,
				0,
				(1 - beat.camIn) * view.pull
			)
		for _, entry in lifting do
			if entry.part.Parent then
				entry.part.CFrame = entry.from
					+ Vector3.yAxis * (BuildScene.LEVEL_LIFT_H * beat.lift)
				entry.part.Transparency = entry.was + (1 - entry.was) * beat.lift
			end
		end
		if not grouped and (beat.dropping or t >= BuildScene.LEVEL_WAIT + BuildScene.LEVEL_IN) then
			groupUp()
		end
		if grouped then
			local n = #groups
			for j = 1, n do
				local p = BuildScene.levelFall(t, j, n)
				if p > 0 then
					local off = BuildScene.LEVEL_DROP_H * (1 - p * p)
					for _, piece in groups[j] do
						if piece.part.Parent then
							piece.part.LocalTransparencyModifier = 0
							piece.part.CFrame = piece.origin + Vector3.yAxis * off
						end
					end
					if p >= 1 and not landed[j] then
						landed[j] = true
						local first = groups[j][1]
						if first then
							Effects.burst(BuildScene.DUST, first.origin.Position)
							BuildMoment.audioPlay(BuildScene.THUD, first.part)
						end
					end
				end
			end
		end
		if beat.finishing and not glowed then
			glowed = true
			-- the warm outline: a Highlight on the biggest new pieces, within the device's budget
			for _, piece in roots do
				if piece.Parent then
					Effects.glow(piece, 1.4)
				end
			end
		end
		while sparkled < beat.sparkles do
			sparkled += 1
			local u = sparkled / BuildScene.LEVEL_SPARKLES
			local across2 = (if sparkled % 2 == 0 then 1 else -1) * width * 0.25
			Effects.burst(
				BuildScene.SPARKLE,
				door.Position
					+ sideways * across2
					+ front * 1.5
					+ Vector3.yAxis * (2 + u * height * 0.8)
			)
		end
		if beat.roof and not roofed then
			roofed = true
			Effects.burst(BuildScene.SPARKLE, door.Position + Vector3.yAxis * (height + 2))
			Effects.burst(
				BuildScene.SPARKLE,
				door.Position + Vector3.yAxis * (height + 3) + sideways * 4
			)
			Effects.burst(
				BuildScene.SPARKLE,
				door.Position + Vector3.yAxis * (height + 3) - sideways * 4
			)
		end
	end
	connection = RunService.PreRender:Connect(function()
		local ok = xpcall(step, function(err: unknown)
			warn(`[BuildScene] {err}`)
		end)
		if not ok then
			finish()
		end
	end)
end

-- The Spa Level's finish: its scene, or with Reduced Motion the new front's outline.
local function finishLevel(id: string, tier: number)
	owned[id] = os.clock()
	if Effects.reducedMotion() then
		levelCalm(tier)
	elseif canPlay() then
		local ok, err = pcall(function()
			playLevel(tier)
		end)
		if not ok then
			warn(`[BuildScene] {err}`)
			playing = false
			BuildMoment.setBusy(false)
			controlHold(false)
		end
	end
end

-- Plays `ghost`'s finish scene now, or its calm finish when no scene can play.
local function run(ghost: Ghost)
	local id = ghost.id
	owned[id] = os.clock()
	local show = isOn(BuildScene.SHOW_FLAG)
	if Effects.reducedMotion() or not canPlay(show or allNow()) then
		dropGhost(id)
		if show and ghost.real then
			calmFinish(id) -- (finishShow) no camera scene, but never nothing
		end
		return
	end
	local ok, err = pcall(function()
		playBuild(ghost)
	end)
	if not ok then
		warn(`[BuildScene] {err}`)
		dropGhost(id)
		playing = false
		BuildMoment.setBusy(false)
		controlHold(false)
	end
end

-- (wallpaperOn) Waits for the server to put built wall look `id` on the walls; false when it does not come: another
-- wallpaper is on, this one waits in Spa decor, and no scene plays. Yields.
local function wallArrived(id: string): boolean
	local limit = os.clock() + BuildScene.LATE_WAIT
	while os.clock() < limit and BuildScene.subjectOf(id) == nil do
		task.wait(0.1)
	end
	if BuildScene.subjectOf(id) == nil then
		return false
	end
	task.wait(0.2) -- its pieces arrive one by one
	return true
end

-- (buildInstant) The wash tub stands in the look tub step `step` gave, or a better one: ScrubController swaps it when
-- the server's word arrives, and only once no cat sits in it.
local function tubArrived(step: number): boolean
	local TubLookRules = shared("TubLookRules")
	local _, slot = myPlot()
	local look = Players.LocalPlayer:GetAttribute(TubLookRules.ATTRIBUTE)
	local at = table.find(TubLookRules.LOOKS, look)
	if slot == nil or at == nil or at < step then
		return false
	end
	local tub = ownTub(slot)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return tub ~= nil
		and tub:GetAttribute(TubLookRules.MODEL_ATTRIBUTE)
			== TubLookRules.asset(look, function(name: string): boolean
				return assets ~= nil and assets:FindFirstChild(name) ~= nil
			end)
end

-- (buildInstant) Waits, at most LATE_WAIT, until what build `id`'s scene plays on is on this device: the server takes
-- its piece out of the stash with the buy, so it can arrive a moment after the word that the build is done. True when
-- it has arrived. Yields only while something is missing.
local function arrived(id: string): boolean
	if BuildScene.arrivesLate(id) then
		return wallArrived(id)
	end
	local limit = os.clock() + BuildScene.LATE_WAIT
	local step = table.find(shared("TubLookRules").IDS, id)
	if step then
		while not tubArrived(step) do
			if os.clock() >= limit then
				return false
			end
			task.wait(0.1)
		end
		return true
	end
	local waited = false
	local count = -1
	while os.clock() < limit do
		local plot, slot = myPlot()
		if plot == nil or slot == nil then
			return false
		end
		local sources, missing = sourcesFor(id, plot, slot)
		local now = 0
		for _, source in sources do
			now += #partsOf(source.asset)
		end
		-- a piece that had to be waited for is whole once a second look finds no more parts
		if not missing and (not waited or now == count) then
			return true
		end
		waited = true
		count = now
		task.wait(0.1)
	end
	return true -- what has arrived plays; with nothing there the build just stands
end

local pumping = false

-- (buildInstant) Plays the waiting builds' scenes one after another, each once nothing else has the camera. The first
-- of a row plays in this very frame.
local function pump()
	if pumping then
		return
	end
	pumping = true
	task.spawn(function()
		while #waiting > 0 do
			local limit = os.clock() + BuildScene.TURN_WAIT
			while (playing or BuildMoment.busy()) and os.clock() < limit do
				task.wait(0.05)
			end
			local build = table.remove(waiting, 1) :: Waiting
			local ok, err = pcall(function()
				build.play()
			end)
			if not ok then
				warn(`[BuildScene] {err}`)
			end
			build.show()
		end
		pumping = false
	end)
end

-- (buildInstant) Puts a build just bought in the row, its real model held back until its own scene.
local function queue(id: string, play: () -> ())
	if #waiting >= BuildScene.QUEUE then
		return -- it just stands, with the cheer's glow (BuildCheer)
	end
	owned[id] = os.clock()
	local plot = myPlot()
	local hidden: { [BasePart]: boolean } = {}
	local stop: (() -> ())? = nil
	if plot and not Effects.reducedMotion() and not BuildMoment.inWash() then
		hidden, stop = hideReal(id, plot)
	end
	table.insert(waiting, {
		id = id,
		play = play,
		show = function()
			if stop then
				stop()
			end
			if playing and playingId == id then
				return -- its scene has the model now, and shows it at the end
			end
			for part in hidden do
				if part.Parent then
					part.LocalTransparencyModifier = 0
				end
			end
		end,
	})
	pump()
end

local function onFinished(rawId: unknown)
	if type(rawId) ~= "string" then
		return
	end
	local id = rawId :: string
	local SpaTierRules = shared("SpaTierRules")
	local up = SpaTierRules.up(id)
	if up ~= nil then
		if not isOn(BuildScene.LEVEL_FLAG) then
			return
		end
		if allNow() then
			queue(id, function()
				finishLevel(id, up.tier)
			end)
		else
			finishLevel(id, up.tier)
		end
		return
	end
	if not isOn(BuildScene.FLAG) then
		return
	end
	readyIds[id] = nil
	if allNow() then
		queue(id, function()
			if not arrived(id) then
				if isOn(BuildScene.SHOW_FLAG) then
					calmFinish(id) -- a cat sits in the tub, or its look has not come: a sparkle where it will show
				end
				return
			end
			local ghost = makeGhost(id)
			if ghost then
				run(ghost)
			end
		end)
		return
	end
	-- a Finish now on a running build has no ghost yet: one is made on the spot from Assets
	local ghost = ghosts[id] or makeGhost(id)
	if ghost == nil then
		-- no model of its own (the VIP Room, the Garden, a tub look): the older moment may still play
		if BuildScene.arrivesLate(id) then
			-- (wallpaperOn) the server puts the wallpaper on the walls as the build finishes: its scene waits a
			-- moment for it to stand in the plot
			task.spawn(function()
				if wallArrived(id) then
					local late = makeGhost(id)
					if late then
						run(late)
					end
				end
			end)
		end
		return
	end
	run(ghost)
end

function BuildScene.owns(id: string): boolean
	local at = owned[id]
	return at ~= nil and os.clock() - at <= BuildScene.OWN_SECONDS
end

-- Does a scene own the finish carried by the BuildFinished moment? `build` is the built model ("<id>", or a catalogue
-- piece "<id>_<spot>"), or the plot itself when CelebrateController found no model.
function BuildScene.ownsModel(build: Instance): boolean
	local name = build.Name
	for id, at in owned do
		if os.clock() - at <= BuildScene.OWN_SECONDS then
			if
				name == id
				or string.sub(name, 1, #id + 1) == `{id}_`
				or string.sub(name, 1, 4) == "Plot"
			then
				return true
			end
		end
	end
	return false
end

function BuildScene.start(onStart: (() -> ())?)
	if started then
		return
	end
	started = true
	onWindows = onStart
	local Remotes = shared("Remotes")
	Remotes.event("Builds").OnClientEvent:Connect(
		function(_builds: unknown, built: unknown, _now: unknown, _credits: unknown, ready: unknown)
			table.clear(readyIds)
			table.clear(builtIds)
			if type(built) == "table" then
				for _, id in built :: { any } do
					if type(id) == "string" then
						builtIds[id] = true
					end
				end
			end
			if type(ready) == "table" then
				for _, id in ready :: { any } do
					if type(id) == "string" then
						readyIds[id] = true
					end
				end
			end
			task.defer(reconcile)
		end
	)
	Remotes.event("BuildFinished").OnClientEvent:Connect(onFinished)
	task.spawn(function()
		while true do
			task.wait(BuildScene.POLL)
			if not playing then
				local ok, err = pcall(function()
					reconcile()
				end)
				if not ok then
					warn(`[BuildScene] {err}`)
				end
			end
		end
	end)
end

return BuildScene
