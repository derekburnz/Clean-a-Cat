--!strict
-- SleepZ: pure rules for the Z's over a sleeping cat with switch sleepSmooth (Derek 2026-11-30: "the Z's are bugging
-- and don't always show them above cats", issue 1384). Effects/CatMotion draws them; nothing here touches Roblox.
--
-- Borrowed from the asset library's nap z's (Roblox-Asset-Library effects/luau-effects, Presets.nap and Logic.napZ):
-- the box hangs up and to the right of the head in the camera's axes (BillboardGui.StudsOffset), so the Z's rise up and
-- away from the cat from any side. Its size and height come from the head's own size, so they clear a big or a small
-- cat's head alike.
--
--   SleepZ.want(was, shut) -> boolean          shown or not, with hysteresis on the eyes' shut value (0 to 1)
--   SleepZ.seen(seen, want, dt) -> number      the group's fade (0 hidden to 1 shown), eased by FADE_IN or FADE_OUT
--   SleepZ.at(i, count, t) -> (x, y, size, fade, tilt)
--                                              z number i of count at t seconds: its place in the box (0 to 1 from the
--                                              left and the top), its size (of a full z), its own fade (0 seen to 1
--                                              clear) and its tilt in degrees
--   SleepZ.place(radius) -> (boxW, boxH, offX, offY)
--                                              studs for a head whose parts reach `radius` studs from its middle
--
-- (sleepStill, issue 3279; Derek 2026-12-16: "cats shouldnt show z's in crate of customer walking and its also
-- floating Z's") A crate cat is marked idle from the moment its customer is drawn, so it fell asleep on the walk in;
-- and CounterCrate hides the real crate and its cat by Transparency once the cat is on the counter, but a BillboardGui
-- is not hidden with its part, so that hidden cat's Z's hung in the air beside the customer. With the switch on, a cat
-- that is being moved or is hidden shows no Z's; they come back once it has been still for STILL_SECONDS.
--   SleepZ.moving(distance, dt) -> boolean     did the cat go `distance` studs in `dt` seconds faster than MOVE_SPEED
--   SleepZ.hidden(transparency, modifier) -> boolean
--                                              is a part with this Transparency and LocalTransparencyModifier unseen
--   SleepZ.calm(movedAt, now) -> boolean       has it been still for STILL_SECONDS since it last moved (nil: never)
--
-- (zRest, issue 3698; Derek 2026-12-20: "make sure sleeping / resting cats still have z's but work properly and not
-- while inside crates") sleepStill let a crate cat's Z's come back once the crate stood still (set down, held by a
-- seated owner); with zRest a cat in a crate never shows them, still or not. And a hotel guest dozing in a bed
-- (hotelLife: a stroll copy, not a cat CatMotion draws) shows them too (Effects/ZCloud, HotelStroll).
--   SleepZ.crated(place, names) -> boolean     is a cat with Idle mark `place`, inside models named `names` (its
--                                              ancestors, nearest first), in a crate
--   SleepZ.dozing(activity, t) -> boolean      does a hotel guest `t` seconds into `activity` show Z's
local SleepZ = {}

SleepZ.FLAG = "sleepSmooth"
SleepZ.ON_AT = 0.9 -- the eyes this shut or more: the Z's come
SleepZ.OFF_AT = 0.6 -- under this: they go
SleepZ.FADE_IN = 0.5 -- seconds
SleepZ.FADE_OUT = 0.35
SleepZ.MAX_DISTANCE = 45
SleepZ.COUNT = 3
SleepZ.LIFE = 2.4 -- seconds one z rises for; a new one starts every LIFE / COUNT
-- in the box: start (X, Y), how far each rises and drifts, start size, fade in and out (of a life), sway and tilt
SleepZ.X = 0.22
SleepZ.Y = 0.86
SleepZ.RISE = 0.76
SleepZ.DRIFT = 0.5
SleepZ.SIZE = 0.45
SleepZ.Z_SIZE = 0.36 -- a full z, of the box's width
SleepZ.Z_FADE_IN = 0.15
SleepZ.Z_FADE_OUT = 0.35
SleepZ.SWAY = 0.07
SleepZ.TILT = 12
-- the box, for a head of REF_RADIUS studs; scaled by the head's radius (never under MIN_SCALE)
SleepZ.REF_RADIUS = 0.75
SleepZ.MIN_SCALE = 0.6
SleepZ.BOX = { 1.8, 2.4 } :: { number }
SleepZ.SIDE = 0.5 -- studs right of the head on screen, at REF_RADIUS
SleepZ.CLEAR = 0.14 -- studs between the head's top and the first z, at REF_RADIUS

SleepZ.STILL_FLAG = "sleepStill"
SleepZ.MOVE_SPEED = 1 -- studs a second; a walking customer does several, an arm's idle sway far less
SleepZ.STILL_SECONDS = 1.2
SleepZ.HIDDEN_AT = 0.98 -- this clear or more: unseen

SleepZ.REST_FLAG = "zRest"
SleepZ.CRATE_PLACE = "carrier" -- IdleRules' mark for a cat in a waiting customer's carrier
-- the models a crated cat sits in: a customer's carrier (FigureService, LineFigure, OwnerPickup), any carrier look
-- (CleanACat_Prop_Carrier, ...Sky, ...Butter, ...Royal) and CounterCrate's local copy set on the counter
SleepZ.CRATE_NAMES =
	table.freeze({ Carrier = true, CleanACat_Fx_CounterCrate = true }) :: { [string]: boolean }
SleepZ.CRATE_PREFIX = "CleanACat_Prop_Carrier"
SleepZ.DOZE = "doze" -- HotelLifeRules' bed activity
SleepZ.DOZE_AFTER = 1.5 -- seconds settled into the bed before the Z's come

function SleepZ.crated(place: unknown, names: { string }): boolean
	if place == SleepZ.CRATE_PLACE then
		return true
	end
	for _, name in names do
		if
			SleepZ.CRATE_NAMES[name]
			or string.sub(name, 1, #SleepZ.CRATE_PREFIX) == SleepZ.CRATE_PREFIX
		then
			return true
		end
	end
	return false
end

function SleepZ.dozing(activity: string, t: number): boolean
	return activity == SleepZ.DOZE and t >= SleepZ.DOZE_AFTER
end

function SleepZ.moving(distance: number, dt: number): boolean
	return dt > 0 and distance > SleepZ.MOVE_SPEED * dt
end

function SleepZ.hidden(transparency: number, modifier: number): boolean
	return 1 - (1 - transparency) * (1 - modifier) >= SleepZ.HIDDEN_AT
end

function SleepZ.calm(movedAt: number?, now: number): boolean
	return movedAt == nil or now - movedAt >= SleepZ.STILL_SECONDS
end

function SleepZ.want(was: boolean, shut: number): boolean
	if was then
		return shut >= SleepZ.OFF_AT
	end
	return shut >= SleepZ.ON_AT
end

function SleepZ.seen(seen: number, want: boolean, dt: number): number
	if want then
		return math.min(1, seen + dt / SleepZ.FADE_IN)
	end
	return math.max(0, seen - dt / SleepZ.FADE_OUT)
end

function SleepZ.at(i: number, count: number, t: number): (number, number, number, number, number)
	local along = ((t / SleepZ.LIFE - (i - 1) / count) % 1)
	local x = SleepZ.X + SleepZ.DRIFT * along + SleepZ.SWAY * math.sin(along * 2 * math.pi)
	local y = SleepZ.Y - SleepZ.RISE * along
	local size = SleepZ.SIZE + (1 - SleepZ.SIZE) * along
	local fade = 0
	if along < SleepZ.Z_FADE_IN then
		fade = 1 - along / SleepZ.Z_FADE_IN
	elseif along > 1 - SleepZ.Z_FADE_OUT then
		fade = (along - (1 - SleepZ.Z_FADE_OUT)) / SleepZ.Z_FADE_OUT
	end
	local tilt = SleepZ.TILT * math.sin(along * 2 * math.pi + 0.6)
	return x, y, size, fade, tilt
end

function SleepZ.place(radius: number): (number, number, number, number)
	local k = math.max(radius / SleepZ.REF_RADIUS, SleepZ.MIN_SCALE)
	local w, h = SleepZ.BOX[1] * k, SleepZ.BOX[2] * k
	-- the first z starts at Y of the box, CLEAR over the head's top
	local up = radius + SleepZ.CLEAR * k + (SleepZ.Y - 0.5) * h
	return w, h, SleepZ.SIDE * k, up
end

return table.freeze(SleepZ)
