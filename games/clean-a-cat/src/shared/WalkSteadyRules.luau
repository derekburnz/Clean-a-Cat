--!strict
-- WalkSteadyRules (switch walkSteady, issue 3213, round 6 of the wash loop polish; needs nextCatCarry): the walk a
-- Next cat tap takes the player on (Spa/AutoWalk) always reaches the tub. The round 6 timing run
-- (docs/playtests/2026-12-15-wash-loop-timing-r6.md) saw it stop and leave the player holding the cat. Causes, from
-- the code:
--   * a cat picked by its face on the recap that is another kind than the front cat: the server said "arms" and then
--     the kind, the client lifted the old kind, started the walk, then started the carry over for the new kind and
--     dropped the walk. With the switch on the server says the kind first (SpaService.sayCarry).
--   * Roblox's touch auto jump (Humanoid.AutoJumpEnabled) near the tub or the counter counted as the player jumping.
--     With the switch on a jump never ends the walk, and auto jump is off while the game walks the player.
--   * a brush of the thumbstick (a tap that slid) counted as a move. With the switch on only a real move ends it:
--     the stick or keys over MOVE_LIVE for MOVE_SECONDS, or over CarryRules.MOVE_DEAD for SLOW_SECONDS. A window
--     opening still ends it. A brush also ends Roblox's own MoveTo, so the leg is sent again once the stick rests.
-- And two waits on the way to Scrub!, cut:
--   * a take the server did not answer was asked again only after 1 s (TakeSteadyRules.RESEND_SECONDS): the second
--     ask now goes QUICK_RESEND after the first (the server's limit is 1 a second, burst 2)
--   * the tub's ask waited for the whole hop (Effects/Carry.HOP_SECONDS): it now goes PLACE_LEAD before the landing,
--     so the server's answer is there as the cat lands
-- Pure numbers. The server's reach checks and rate limits are unchanged.
--
--   WalkSteadyRules.held(move, heldFor, dt) -> number                seconds the stick or keys have been off rest
--   WalkSteadyRules.stops(on, move, heldFor, jumping, promptsOn) -> boolean   the player takes the walk over now?
--   WalkSteadyRules.again(on, left, age, tries) -> boolean           send this leg's MoveTo again?
--   WalkSteadyRules.resend(on, sends, old) -> number                 seconds after take ask number `sends`
--   WalkSteadyRules.placeWait(on, hop) -> number?                    seconds into the hop the tub's ask goes
local CarryRules = require(script.Parent:WaitForChild("CarryRules"))

local WalkSteadyRules = {}

WalkSteadyRules.FLAG = "walkSteady"
WalkSteadyRules.MOVE_LIVE = 0.25 -- a move vector longer than this, held MOVE_SECONDS, is the player walking
WalkSteadyRules.MOVE_SECONDS = 0.12
WalkSteadyRules.SLOW_SECONDS = 0.4 -- a soft push of the stick (over CarryRules.MOVE_DEAD) held this long counts too
WalkSteadyRules.NEAR = 1.5 -- studs, flat: a leg that ended this near its corner got there
WalkSteadyRules.MOVE_TO_LIMIT = 7.5 -- seconds: Roblox ends a MoveTo by itself after 8; such a leg is blocked
WalkSteadyRules.STALL_SECONDS = 0.3 -- standing still this long mid leg: the MoveTo was lost
WalkSteadyRules.RETRIES = 8 -- a walk sends lost legs again this often at most
WalkSteadyRules.QUICK_RESEND = 0.25
WalkSteadyRules.PLACE_LEAD = 0.2

local function seconds(n: number): number
	return if n == n then math.max(n, 0) else 0 -- NaN counts as none
end

-- Seconds the controls' move vector has been off rest, after a frame of `dt` seconds with it at `move`: 0 at rest.
function WalkSteadyRules.held(move: Vector3, heldFor: number, dt: number): number
	if move.Magnitude <= CarryRules.MOVE_DEAD then
		return 0
	end
	return seconds(heldFor) + seconds(dt)
end

-- Whether a walk the game started ends now for the player. Off: CarryRules.walkStops (any move, a jump, a window).
-- On: a window (`promptsOn` false), or a real move: off rest for `heldFor` seconds (WalkSteadyRules.held). A jump
-- never ends it: touch auto jump is not the player's.
function WalkSteadyRules.stops(
	on: boolean,
	move: Vector3,
	heldFor: number,
	jumping: boolean,
	promptsOn: boolean
): boolean
	if not on then
		return CarryRules.walkStops(move, jumping, promptsOn)
	end
	if not promptsOn then
		return true
	end
	local size = move.Magnitude
	if size <= CarryRules.MOVE_DEAD then
		return false
	end
	if size > WalkSteadyRules.MOVE_LIVE and heldFor >= WalkSteadyRules.MOVE_SECONDS then
		return true
	end
	return heldFor >= WalkSteadyRules.SLOW_SECONDS
end

-- Whether a leg whose MoveTo ended (or stalled) `left` studs from its corner, `age` seconds after it was sent, is
-- sent again: it was lost to a brush of the stick, not reached and not blocked. `tries`: legs sent again so far.
function WalkSteadyRules.again(on: boolean, left: number, age: number, tries: number): boolean
	return on
		and left > WalkSteadyRules.NEAR
		and age < WalkSteadyRules.MOVE_TO_LIMIT
		and tries < WalkSteadyRules.RETRIES
end

-- Seconds to wait after take ask number `sends` (1 is the first) before the next: the second ask comes quickly, in
-- case the first reached the server a moment before the cat sat. Never longer than `old`.
function WalkSteadyRules.resend(on: boolean, sends: number, old: number): number
	if on and sends == 1 then
		return math.min(WalkSteadyRules.QUICK_RESEND, seconds(old))
	end
	return old
end

-- Seconds into a hop of `hop` seconds at which the tub's ask goes; nil when it waits for the landing as before.
function WalkSteadyRules.placeWait(on: boolean, hop: number): number?
	if not on then
		return nil
	end
	return seconds(seconds(hop) - WalkSteadyRules.PLACE_LEAD)
end

return table.freeze(WalkSteadyRules)
