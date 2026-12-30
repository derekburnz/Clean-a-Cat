--!strict
-- WashScreenRules: the wash minigame on its own screen (switch washScreen, issue 856). Derek on dev, 2026-11-26:
-- "dont show walk, and dont show buy either of these during minigame", and "make the cat washing minigame a whole
-- different screen ... don't make it still show stuff in background that way they can focus and don't have any of
-- the regular hud on the screen during washing minigame".
--
-- While the close-up wash view is up (Spa/WashView), WashScreenController draws a clean room around the shot (Model-
-- Agent's CleanACat_Area_WashRoom, or a plain pastel box until it exists) and hides on this device every other part
-- inside it, keeping only what sits close to the cat (the tub or station, the cat, its bubbles). The prompt pills,
-- the Walk button, Roblox's player list and the regular HUD hide too; the minigame's own step counter, progress bar
-- and tool tray stay. Nothing here is sent to the server, so the wash's server checks do not change.
--
-- Pure and shared, so the specs can check the room's sums.

local WashScreenRules = {}

WashScreenRules.FLAG = "washScreen"
WashScreenRules.ROOM_ASSET = "CleanACat_Area_WashRoom"
WashScreenRules.ROOM_NAME = "CleanACat_WashRoom" -- the drawn room, in Workspace, on this device only

-- The room around the shot's spot, in studs: HALF wide each way from the spot along the floor, from the floor up to
-- HEIGHT. The wash camera sits about 6 studs out and 4.5 up from the cat (Effects/WashCamera's scene), so 10 keeps it
-- inside with room to spare at every station.
WashScreenRules.HALF = 13 -- the front camera (issue 924) stands about 9 studs out, 1.5 beyond the tub: kept inside
WashScreenRules.HEIGHT = 12
WashScreenRules.WALL = 1 -- the placeholder walls' thickness
WashScreenRules.FLOOR_LIFT = 0.05 -- the placeholder floor sits this far over the spot, clear of the plot's floor
-- Parts whose middle is within KEEP studs of the spot along the floor stay: the tub or station, the cat in it and its
-- bubbles. The Tools board and the next tub stand further out than that.
WashScreenRules.KEEP = 4.5 -- the 1.3x tub (issue 878) is 3 studs from its middle to its rim
WashScreenRules.REFRESH = 0.5 -- seconds between looks for new parts in the room (a passer by, a new prop)
-- Switch washSeal (issue 1729, Derek 2026-12-04: "during minigame can still see cats being brought around flashing in
-- and out of minigame scene this should be completely seperate"). A helper's carried cat is a new copy each fetch, and
-- the carry and the figures write their own LocalTransparencyModifier on their parts (a fade in, a show after a
-- pick-up), which undid the room's hide until its next look. With the switch on: every frame, just before the frame
-- draws, each part the room hid is hidden again; the room looks for new parts every SEAL_REFRESH seconds; and a part
-- added to a plot inside the room is hidden as soon as it is set up.
WashScreenRules.SEAL_FLAG = "washSeal"
WashScreenRules.SEAL_REFRESH = 0.1
WashScreenRules.LIGHT_FLAG = "washLight" -- (issue 5253) see WashScreenController's lightOn

-- Switch washClear (issue 1605, the QA sweep of 2026-12-03: "a grey wall panel blocks the left side of the wash
-- view"; both causes found by Model-Agent).
--   boards      The Tools board and the Builder's board (Spa/BoardProp) stand straight under Workspace with CanQuery
--               off, so neither the room's part query nor its list of the plots' parts saw them: from the front
--               camera the Tools board's plain back covered the left fifth of the screen. BoardProp marks its boards
--               with HIDE_ATTRIBUTE and the wash screen lists every marked thing under Workspace as well.
--   long parts  keeps looks at a part's middle only, so at a tub near the plot's edge a 34 stud side wall and its
--               bands, whose middles are 3 to 4 studs from the station, stayed shown beside the cat. Nothing that
--               belongs to a station is longer than about 7 studs, so a part longer than KEEP_LONGEST is never kept.
WashScreenRules.CLEAR_FLAG = "washClear"
WashScreenRules.HIDE_ATTRIBUTE = "WashHide"
WashScreenRules.KEEP_LONGEST = 12

-- Switch washStage (issue 2619, Derek on dev, 2026-12-09: "can still see the water from helper guns and sometimes
-- helper phase in and out of minigame is it possible to make the minigame happen in entire different scene/area").
-- The wash room becomes a stage of its own: nothing from the spa that moves shows on it, wherever it stands.
--   helper effects  Every effects folder and Terrain attachment named CleanACat_Fx* counted as the wash's own, so a
--                   helper's water line (a Beam on Terrain), its tool and its puffs were never hidden or switched off.
--                   With the switch a name in FOREIGN_FX, or one that starts with FOREIGN_FX_PREFIX, is not the
--                   wash's (washFx), and its effects go off wherever they are.
--   figures         A helper (CleanACat_NPC_Staff_*) is a plain model in the plot, so it was only hidden by the
--                   room's look every SEAL_REFRESH seconds and kept when it walked within KEEP of the tub: it phased
--                   in and out. With the switch every figure (a model named with a FIGURE_PREFIXES prefix, a folder
--                   in FIGURE_FOLDERS, any Humanoid or AnimationController model, another player) is hidden at once
--                   and every frame wherever it stands, the tub included.
--   fades           A part the room hid is hidden again the moment other code writes its LocalTransparencyModifier
--                   (a carry's fade in, a figure's show), so it never shows for a frame.
WashScreenRules.STAGE_FLAG = "washStage"
WashScreenRules.FX_PREFIX = "CleanACat_Fx"
WashScreenRules.FOREIGN_FX_PREFIX = "CleanACat_Fx_Helper" -- HelperWash: tool, tip, puff, water, water end
WashScreenRules.FOREIGN_FX = table.freeze({
	CleanACat_Fx_CounterCrate = true,
	CleanACat_Fx_CatWalkOut = true,
	CleanACat_Fx_CatGoingHome = true,
	CleanACat_Fx_Leaving = true,
	CleanACat_Fx_WorkerBar = true,
	CleanACat_Fx_Zzz = true,
}) :: { [string]: boolean }
WashScreenRules.FIGURE_PREFIXES = table.freeze({
	"CleanACat_NPC_", -- helpers, customers, the builder, Jo
	"CleanACat_Cat_", -- the counter cats, helpers' cats, a helper's carried cat
}) :: { string }
WashScreenRules.FIGURE_FOLDERS = table.freeze({
	CleanACat_FetchHeld = true, -- HelperFetchController's held copy
	GroupStandHop = true, -- GroupStandController's hopping copy
}) :: { [string]: boolean }

-- Switch washToolSeen (issue 2814; the store page video reshoot, 2026-12-10: the player's tool never showed on the
-- cat in the wash view). Spa/ToolOnCat's copy of the tool is a model straight under Workspace with CanQuery off, so
-- washSeal listed it as a loose part, hid it the first frame it stood more than KEEP studs from the spot (floating
-- beside the cat, the perfume held back) and then kept it hidden for the rest of the wash. ToolOnCat marks its copy
-- with OWN_ATTRIBUTE; with the switch the wash screen counts a marked model as its own and never hides it.
WashScreenRules.TOOL_FLAG = "washToolSeen"
WashScreenRules.OWN_ATTRIBUTE = "WashOwn"

-- (washToolSeen) Is a Workspace child whose OWN_ATTRIBUTE reads `mark` the wash's own, with the switch `on`?
function WashScreenRules.ownMark(mark: unknown, on: boolean): boolean
	return on and mark == true
end

-- Switch sudsHop (issue 4130; Derek 2026-12-23: in the tutorial "it kinda just blanks then he appears in the bathtub
-- instead of the normal animation it shows when you do it with a customer cat later"). A customer's carried cat is a
-- model straight under Workspace named CARRIED, which the wash screen never hides, so its hop into the tub shows as
-- the camera glides in. The opening's kitten kept its asset's name (CleanACat_Cat_Suds_Dirty_Loaf) inside the
-- opening's folder, so washStage counted it as a figure and hid it the moment the room appeared, part way through
-- his hop: an empty tub until the server's kitten came. With the switch, OpeningController sets him down under the
-- carried cat's name (heldName), straight under Workspace, and he is treated as a customer's cat is.
WashScreenRules.SUDS_HOP_FLAG = "sudsHop"
WashScreenRules.CARRIED = "CleanACat_CarriedCat" -- the player's own cat on its way into the tub (CarryController)

-- (sudsHop) The name a held cat named `name` hops into the tub under: with the switch `on`, the carried cat's.
function WashScreenRules.heldName(name: string, on: boolean): string
	return if on then WashScreenRules.CARRIED else name
end

-- Switch washTubsHide (issue 4687; Derek 2026-12-25: "helpers tubs /helpers tubs cats showing in corner of minigame").
-- The room is drawn turned with the plot, but what stands in it was looked for in a square along the world's own X and
-- Z. On the town ring four of the six plots are turned 60 or 120 degrees, so two of the room's corners were never
-- looked at: Lou's wash stand (12 studs left of the tub and 10.8 behind it) stood in one of them in plain view, with
-- the cat in it. With the switch:
--   * the room is looked at in its own axes (turned), so all of it is cleared on every plot;
--   * every helper's wash stand, the cat and the helper at it, and the Second, Third and Fourth Tub are hidden by what
--     they are, wherever they stand and whenever they load (WashScreenController's helperStand; needs washStage).
WashScreenRules.TUBS_FLAG = "washTubsHide"

-- (washTubsHide) `point` turned round `spot` into the axes of a room that faces `ahead`: what inRoom and reaches take
-- for a turned room. A room that faces the world's own -Z changes nothing. `ahead` is read flat.
function WashScreenRules.turned(point: Vector3, spot: Vector3, ahead: Vector3): Vector3
	local flat = Vector3.new(ahead.X, 0, ahead.Z)
	if flat.Magnitude < 0.01 then
		return point
	end
	local front = flat.Unit
	local d = point - spot
	-- the room's right is front x up, its back is -front
	return spot + Vector3.new(d.Z * front.X - d.X * front.Z, d.Y, -(d.X * front.X + d.Z * front.Z))
end

-- Is a Workspace or Terrain child named `name` one of the wash's own effects? With `stage` (switch washStage) a
-- helper's or another figure's effects are not.
function WashScreenRules.washFx(name: string, stage: boolean): boolean
	local prefix = WashScreenRules.FX_PREFIX
	if string.sub(name, 1, #prefix) ~= prefix then
		return false
	end
	if not stage then
		return true
	end
	local foreign = WashScreenRules.FOREIGN_FX_PREFIX
	return string.sub(name, 1, #foreign) ~= foreign and not WashScreenRules.FOREIGN_FX[name]
end

-- (washStage) Is a model or folder named `name` a figure, by its name alone?
function WashScreenRules.figureName(name: string): boolean
	if WashScreenRules.FIGURE_FOLDERS[name] then
		return true
	end
	for _, prefix in WashScreenRules.FIGURE_PREFIXES do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

-- The placeholder's look: Bubble Pastel teal walls, a lighter floor.
WashScreenRules.WALL_COLOR = Color3.fromRGB(168, 224, 226)
WashScreenRules.FLOOR_COLOR = Color3.fromRGB(226, 246, 244)

-- Is `point` inside the room around `spot` (only its position counts; the room is flat and square)?
function WashScreenRules.inRoom(point: Vector3, spot: Vector3): boolean
	local h = WashScreenRules.HALF
	local d = point - spot
	return math.abs(d.X) <= h and math.abs(d.Z) <= h and d.Y >= -1 and d.Y <= WashScreenRules.HEIGHT
end

-- May a part whose middle is at `point` and that reaches `radius` studs from it stand partly inside the room around
-- `spot`? (A figure poking through a wall counts.)
function WashScreenRules.reaches(point: Vector3, radius: number, spot: Vector3): boolean
	local h = WashScreenRules.HALF + radius
	local d = point - spot
	return math.abs(d.X) <= h
		and math.abs(d.Z) <= h
		and d.Y >= -1 - radius
		and d.Y <= WashScreenRules.HEIGHT + radius
end

-- Does a part whose middle is at `point` stay shown in the room around `spot`?
function WashScreenRules.keeps(point: Vector3, spot: Vector3): boolean
	local d = point - spot
	return Vector2.new(d.X, d.Z).Magnitude <= WashScreenRules.KEEP
end

-- (washClear) Is a part of this `size` too long to be a piece of the station (a wall, a band, a floor)?
function WashScreenRules.long(size: Vector3): boolean
	return math.max(size.X, size.Y, size.Z) > WashScreenRules.KEEP_LONGEST
end

-- (washClear) keeps for a part of `size`: with `clear` (the switch) a long part is never kept.
function WashScreenRules.keepsPart(
	point: Vector3,
	size: Vector3,
	spot: Vector3,
	clear: boolean
): boolean
	if clear and WashScreenRules.long(size) then
		return false
	end
	return WashScreenRules.keeps(point, spot)
end

-- The front view (Derek on dev, 2026-11-26: "try to face the cat from the front for most minigames possible not
-- looking sideways", then "for the cleaning minigames give a more front view of the cat not from above"). On the wash
-- screen the camera stands on the side the cat's face is on (his pivot's LookVector, Model-Agent) at about his eye
-- level, EYE_ABOVE over his eyes, looking at his middle; with no eyes to read it looks FRONT_PITCH degrees down.
WashScreenRules.FRONT_PITCH = 10
WashScreenRules.EYE_ABOVE = 0.3
WashScreenRules.MAX_PITCH = 20 -- never steeper than this, even for a cat whose eyes sit far over his middle

-- How big the cat is framed (issue 924, Sync-Agent on iPhone 13: at 44% of the screen height the step dots sat over his
-- head and the tub's lower half was cut off). His bounding box fills FRONT_FILL of the screen height and its middle
-- sits FRONT_DROP of the screen height under the screen's middle: his head clears the step dots (about the top third)
-- and the tub's rim stays above the tool tray.
WashScreenRules.FRONT_FILL = 0.35
WashScreenRules.FRONT_DROP = 0.04

-- The camera's distance from a cat whose box is `boxHeight` tall, for a vertical field of view of `fov` degrees. He
-- fills FRONT_FILL of the screen's height, or `fill` (switch washNear, WashNearRules).
function WashScreenRules.frontDistance(boxHeight: number, fov: number, fill: number?): number
	return boxHeight / ((fill or WashScreenRules.FRONT_FILL) * 2 * math.tan(math.rad(fov) / 2))
end

-- How far over the box's middle the camera looks, at `distance` with `fov`, so the cat sits FRONT_DROP (or `drop`)
-- lower.
function WashScreenRules.frontLookUp(distance: number, fov: number, drop: number?): number
	return (drop or WashScreenRules.FRONT_DROP) * 2 * distance * math.tan(math.rad(fov) / 2)
end

-- Where the camera stands for a front view that looks at `look`: `distance` studs out along `facing` (flattened), at
-- height `eyeY` + EYE_ABOVE when given, else FRONT_PITCH degrees above `look`; the slope is held to MAX_PITCH. Spa/
-- WashView looks from there at `look`.
function WashScreenRules.frontFrom(
	look: Vector3,
	facing: Vector3,
	distance: number,
	eyeY: number?
): Vector3
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local ahead = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
	local pitch = math.rad(WashScreenRules.FRONT_PITCH)
	if eyeY ~= nil then
		local rise = math.clamp(eyeY + WashScreenRules.EYE_ABOVE - look.Y, -distance, distance)
		pitch = math.asin(rise / distance)
	end
	local most = math.rad(WashScreenRules.MAX_PITCH)
	pitch = math.clamp(pitch, -most, most)
	return look
		+ ahead * (distance * math.cos(pitch))
		+ Vector3.yAxis * (distance * math.sin(pitch))
end

-- (switch hintOnCat, issue 2105, Derek 2026-12-08: the wash hints did not sit on the part of the cat each step works
-- on) The show-how finger (UI/HUD/ShowHow) used the cat's middle from the last touch, or a fixed spot over the tub,
-- so on a big cat, a turned cat or a later station it rubbed the tub or the air. With the switch on it is aimed each
-- frame at a point on the cat, read from his model (ScrubController.hintSpot), so it stays there as he turns and the
-- camera moves. Each hand step has its body area:
--   scrub   "mud"   the mud patch left that faces the camera most (the one the sponge can reach)
--   lather  "body"  the middle of his body, the fur the soap coats
--   rinse   "foam"  the foam puff left that faces the camera most, else his body
--   brush   "back"  a little over his middle, so the strokes run down his back (the brush dries him too)
-- None of them is ever on his face: a point within FACE_CLEAR of his head is moved out to that distance. The claws
-- and the bow keep their own spots (ScrubController.nextClaw, .nextBow), and the photo taps the camera.
WashScreenRules.HINT_FLAG = "hintOnCat"
WashScreenRules.HINT_AREA = table.freeze({
	scrub = "mud",
	lather = "body",
	rinse = "foam",
	brush = "back",
}) :: { [string]: string }
WashScreenRules.FACE_CLEAR = 1 -- studs kept between the hint and the middle of his head
WashScreenRules.BACK_UP = 0.15 -- of his height: how far over his middle the brush's hint sits

-- The body area of hand step `step` (PickToolRules' names), or nil for a step whose hint is not on the fur.
function WashScreenRules.hintArea(step: string?): string?
	if step == nil then
		return nil
	end
	return WashScreenRules.HINT_AREA[step]
end

-- `point` moved out to FACE_CLEAR from `head` when it is closer; straight down from the head when the two are one.
function WashScreenRules.offFace(point: Vector3, head: Vector3?): Vector3
	if head == nil then
		return point
	end
	local away = point - head
	if away.Magnitude >= WashScreenRules.FACE_CLEAR then
		return point
	end
	local way = if away.Magnitude > 0.01 then away.Unit else -Vector3.yAxis
	return head + way * WashScreenRules.FACE_CLEAR
end

-- Where on the cat the hint for hand step `step` sits, in the world. `spots` are the step's marks still left (the mud
-- patches for the scrub, the foam puffs for the rinse), `middle` and `height` his box's middle and height, `head` his
-- head's middle, `toCamera` the way from his middle to the camera. nil for a step with no body area.
function WashScreenRules.hintAnchor(
	step: string?,
	spots: { Vector3 },
	middle: Vector3,
	height: number,
	head: Vector3?,
	toCamera: Vector3
): Vector3?
	local area = WashScreenRules.hintArea(step)
	if area == nil then
		return nil
	end
	if area == "mud" or area == "foam" then
		-- the mark most turned to the camera, skipping any on his face while another is left
		local look = if toCamera.Magnitude > 0.01 then toCamera.Unit else Vector3.zero
		local best: Vector3? = nil
		local bestScore = -math.huge
		for _, spot in spots do
			local out = spot - middle
			local score = if out.Magnitude > 0.01 then out.Unit:Dot(look) else 1
			if head and (spot - head).Magnitude < WashScreenRules.FACE_CLEAR then
				score -= 10
			end
			if score > bestScore then
				best, bestScore = spot, score
			end
		end
		if best then
			return WashScreenRules.offFace(best, head)
		end
	end
	local lift = if area == "back" then WashScreenRules.BACK_UP * height else 0
	return WashScreenRules.offFace(middle + Vector3.yAxis * lift, head)
end

-- Is the wash screen on, given the switch reader?
function WashScreenRules.on(isOn: (string) -> boolean): boolean
	return isOn(WashScreenRules.FLAG)
end

return table.freeze(WashScreenRules)
