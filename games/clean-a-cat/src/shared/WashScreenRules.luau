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

-- The camera's distance from a cat whose box is `boxHeight` tall, for a vertical field of view of `fov` degrees.
function WashScreenRules.frontDistance(boxHeight: number, fov: number): number
	return boxHeight / (WashScreenRules.FRONT_FILL * 2 * math.tan(math.rad(fov) / 2))
end

-- How far over the box's middle the camera looks, at `distance` with `fov`, so the cat sits FRONT_DROP lower.
function WashScreenRules.frontLookUp(distance: number, fov: number): number
	return WashScreenRules.FRONT_DROP * 2 * distance * math.tan(math.rad(fov) / 2)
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

-- Is the wash screen on, given the switch reader?
function WashScreenRules.on(isOn: (string) -> boolean): boolean
	return isOn(WashScreenRules.FLAG)
end

return table.freeze(WashScreenRules)
