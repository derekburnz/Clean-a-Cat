--!strict
-- FreePetShowRules: the free pet stand's show (switch freePetStand, issue 3600; Derek 2026-12-20: "free pet circle
-- doesn't work and the station/pet for it kind of sucks ... re-work that area/menu"). With the switch on the town's
-- Spot_Gift stands Model-Agent's CleanACat_Prop_FreePetStand (TownPropRules swap): a big open gift crate on a mint dais
-- under a candy canopy, in place of the group stand's fixed Starcoat on a plinth. The pets the group gift crate holds
-- (CrateRules.odds(CRATE), the same list and order as the card's faces) take turns popping out of the crate: the lid
-- bumps, a pet rises over the rim with a little overshoot, sways and bobs, then sinks back in; the star over the canopy
-- turns. So the stand shows what is inside the free gift, every pet the card's odds name, from a distance.
-- Client only and looks only (FreePetShowController): only on this device, only while the camera is within NEAR studs.
-- With Reduced Motion one pet stands still over the rim, the lid and the star stay still. Pure, so specs cover it.
local FreePetShowRules = {}

FreePetShowRules.FLAG = "freePetStand"
FreePetShowRules.ASSET = "CleanACat_Prop_FreePetStand"
-- (freePetSign, issue 4054) the free pet sign in its place runs the same show: its crate, lid and ShowSeat are named
-- alike, and it has no star (FreePetSignRules.ASSET, kept as a plain string so this module needs nothing)
FreePetShowRules.SIGN_ASSET = "CleanACat_Prop_FreePetSign"
FreePetShowRules.CRATE = "gift" -- the crate kind whose pets take turns (CrateRules.odds)
FreePetShowRules.LID = "_Lid_Swing" -- name ending of the lid's Model; it turns about its pivot's X
FreePetShowRules.STAR = "_Star_Glow" -- name ending of the star's Model; it turns about its pivot's Y
FreePetShowRules.SEAT = "ShowSeat" -- the Attachment on the crate's floor a pet rises from
FreePetShowRules.SCALE_ATTRIBUTE = "ShowScale" -- on the stand: a pet's size over its own PetScale
FreePetShowRules.RISE_ATTRIBUTE = "ShowRise" -- on the stand: studs from ShowSeat to a popped pet's feet
FreePetShowRules.LID_ATTRIBUTE = "LidPopDegrees" -- on the stand: how far the lid bumps open as a pet pops
FreePetShowRules.SPIN_ATTRIBUTE = "SpinSeconds" -- on the star: seconds a turn
FreePetShowRules.SHOW_NAME = "FreePetShow" -- the popping pet's Model on this device

FreePetShowRules.NEAR = 160 -- studs from the camera to the stand; farther, nothing moves
FreePetShowRules.CHECK_SECONDS = 0.5 -- how often the stand, the switch and the distance are looked up
FreePetShowRules.FRAME_SECONDS = 1 / 30 -- the show moves at most 30 times a second (a pet is up to 185 parts)
FreePetShowRules.RISE = 0.55 -- seconds a pet takes to pop up
FreePetShowRules.HOLD = 2.6 -- seconds it stays up
FreePetShowRules.SINK = 0.45 -- seconds it takes to sink back in
FreePetShowRules.GAP = 0.5 -- seconds with the crate empty before the next pet
FreePetShowRules.TURN = FreePetShowRules.RISE
	+ FreePetShowRules.HOLD
	+ FreePetShowRules.SINK
	+ FreePetShowRules.GAP
FreePetShowRules.LID_SECONDS = 0.4 -- the lid's bump, as a pet starts up
FreePetShowRules.SWAY = math.rad(16) -- a pet's side to side look while up
FreePetShowRules.SWAY_SECONDS = 2.6
FreePetShowRules.BOB = 0.12 -- studs a pet bobs while up
FreePetShowRules.BOB_SECONDS = 1.3
FreePetShowRules.SPIN_SECONDS = 12 -- the star's turn when it has no SpinSeconds

-- `rise` 0 is down in the crate, 1 over the rim (a little over 1 as it pops); `fade` 0 seen, 1 hidden; `yaw` radians;
-- `bob` studs; `lid` 0 shut as built, 1 bumped LidPopDegrees further open.
export type Pose = { rise: number, fade: number, yaw: number, bob: number, lid: number }

local function clamp01(x: number): number
	return math.clamp(if x == x then x else 0, 0, 1)
end

-- Ease out with a small overshoot past 1 (easings.net easeOutBack).
function FreePetShowRules.outBack(x: number): number
	local at = clamp01(x)
	if at <= 0 or at >= 1 then
		return at
	end
	local k = at - 1
	local c1 = 1.70158
	return 1 + (c1 + 1) * k * k * k + c1 * k * k
end

-- The pose `t` seconds into one pet's turn (0 to TURN).
function FreePetShowRules.pose(t: number): Pose
	local at = math.clamp(if t == t then t else 0, 0, FreePetShowRules.TURN)
	local up = FreePetShowRules.RISE
	local held = up + FreePetShowRules.HOLD
	local down = held + FreePetShowRules.SINK
	local rise, fade = 0, 1
	if at < up then
		local k = at / up
		rise = FreePetShowRules.outBack(k)
		fade = 1 - clamp01(k * 2.5) -- seen within the first part of the pop, while still in the crate
	elseif at < held then
		rise, fade = 1, 0
	elseif at < down then
		local k = (at - held) / FreePetShowRules.SINK
		rise = 1 - k * k
		fade = clamp01((k - 0.4) / 0.6) -- fades once it is back under the rim
	end
	local seen = 1 - fade
	local since = at - up
	local sway = math.sin(2 * math.pi * at / FreePetShowRules.SWAY_SECONDS) * FreePetShowRules.SWAY
	local bob = if at >= up and at < held
		then math.sin(2 * math.pi * since / FreePetShowRules.BOB_SECONDS) * FreePetShowRules.BOB
		else 0
	local lid = if at < FreePetShowRules.LID_SECONDS
		then math.sin(math.pi * at / FreePetShowRules.LID_SECONDS)
		else 0
	return { rise = rise, fade = fade, yaw = sway * seen, bob = bob, lid = lid }
end

-- Reduced Motion: one pet stands still over the rim.
function FreePetShowRules.still(): Pose
	return { rise = 1, fade = 0, yaw = 0, bob = 0, lid = 0 }
end

-- Whose turn it is `elapsed` seconds into the show with `count` pets, and seconds into that turn. Index 0 when none.
function FreePetShowRules.turn(elapsed: number, count: number): (number, number)
	if count < 1 then
		return 0, 0
	end
	local at = math.max(if elapsed == elapsed then elapsed else 0, 0)
	local index = math.floor(at / FreePetShowRules.TURN) % count + 1
	return index, at % FreePetShowRules.TURN
end

-- The star's turn in radians `elapsed` seconds in, one turn each `seconds` (SPIN_SECONDS when not a number over 0).
function FreePetShowRules.spin(elapsed: number, seconds: number?): number
	local each = if type(seconds) == "number" and seconds > 0
		then seconds
		else FreePetShowRules.SPIN_SECONDS
	local at = if elapsed == elapsed then elapsed else 0
	return (at / each % 1) * 2 * math.pi
end

-- Whether the show runs: the switch is on, the placed stand is this asset (or the sign) and the camera is near it.
function FreePetShowRules.runs(on: boolean, asset: any, distance: number): boolean
	return on
		and (asset == FreePetShowRules.ASSET or asset == FreePetShowRules.SIGN_ASSET)
		and distance == distance
		and distance <= FreePetShowRules.NEAR
end

-- A number attribute's value when it is a number over 0, else `default`.
function FreePetShowRules.positive(value: any, default: number): number
	return if type(value) == "number" and value == value and value > 0 then value else default
end

return FreePetShowRules
