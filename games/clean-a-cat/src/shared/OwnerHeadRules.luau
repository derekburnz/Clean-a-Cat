--!strict
-- OwnerHeadRules: the pure numbers and choices behind the owner heads (switch ownerHeads, issue 2610; Derek
-- 2026-12-09: "add the player floating head way above their spa's in the sky ... that way people can checkout their
-- friends spa's or find their own again easily"). OwnerHeadController draws, on each client, the owner's Roblox
-- headshot in a round frame with their display name under it, high over every spa somebody owns. Your own spa's head
-- has a gold ring and a gold name; everyone else's a navy ring and a white name. Nothing else is shown. No Roblox
-- services here, so the cloud specs run it.
local OwnerHeadRules = {}

OwnerHeadRules.FLAG = "ownerHeads"
OwnerHeadRules.WAIT_FLAG = "headsWait"

-- Height: at least MIN_LIFT studs over the plot's pivot (its floor), and CLEAR studs over the plot's top once the
-- plot model is on this client; never more than MAX_LIFT, so a tall prop cannot push a head out of sight.
OwnerHeadRules.MIN_LIFT = 55
OwnerHeadRules.CLEAR = 22
OwnerHeadRules.MAX_LIFT = 90
-- The head sits over the middle of the building, a little behind the pivot (the plot's spots run from -17 at the
-- front to +10 at the back on Z).
OwnerHeadRules.CENTRE_Z = -3

-- Size: studs that shrink with distance, plus fixed pixels, so a head across the town ring (300 studs) still shows
-- at about 50 px on a small phone, and one close by is not a wall.
OwnerHeadRules.HEAD_STUDS = 9
OwnerHeadRules.HEAD_PIXELS = 44
OwnerHeadRules.NAME_STUDS = 2.6
OwnerHeadRules.NAME_PIXELS = 16
OwnerHeadRules.NAME_MAX_TEXT = 40
OwnerHeadRules.NAME_MIN_TEXT = 12
OwnerHeadRules.MAX_DISTANCE = 2000 -- the far end of the wide street from the other, and the whole ring
OwnerHeadRules.MAX_NAME = 14 -- longer display names end in "..."

-- A slow float: BOB studs up and back over BOB_TIME seconds each way; none with Reduced Motion on.
OwnerHeadRules.BOB = 1.2
OwnerHeadRules.BOB_TIME = 2.2

OwnerHeadRules.INK = "2F3E5C" -- pants_navy, the spa sign's ink
OwnerHeadRules.GOLD = "FFD84D" -- the tutorial ring's gold: "this one is yours"
OwnerHeadRules.CREAM = "FFF6D6" -- behind the headshot, the spa sign's face
OwnerHeadRules.WHITE = "FFFFFF"
OwnerHeadRules.RING = 3 -- px
OwnerHeadRules.OWN_RING = 5 -- px

export type Look = { ring: string, ringWidth: number, name: string }

-- How far over the pivot the head floats. `top` is the plot's top over the pivot, or nil while the plot is not here.
function OwnerHeadRules.lift(top: number?): number
	local want = OwnerHeadRules.MIN_LIFT
	if top ~= nil and top == top then
		want = math.max(want, top + OwnerHeadRules.CLEAR)
	end
	return math.min(want, OwnerHeadRules.MAX_LIFT)
end

-- The ring and name colours: gold for the local player's own spa.
function OwnerHeadRules.look(own: boolean): Look
	local look: Look = if own
		then {
			ring = OwnerHeadRules.GOLD,
			ringWidth = OwnerHeadRules.OWN_RING,
			name = OwnerHeadRules.GOLD,
		}
		else {
			ring = OwnerHeadRules.INK,
			ringWidth = OwnerHeadRules.RING,
			name = OwnerHeadRules.WHITE,
		}
	return look
end

-- The name under the head: the display name, or the user name when it is empty, cut to MAX_NAME characters with
-- "..." (counted in UTF-8 characters, so a name is never cut inside one).
function OwnerHeadRules.label(displayName: string, userName: string): string
	local name = if displayName ~= "" then displayName else userName
	local length = utf8.len(name)
	if length == nil or length <= OwnerHeadRules.MAX_NAME then
		return name
	end
	local cut = utf8.offset(name, OwnerHeadRules.MAX_NAME)
	if cut == nil then
		return name
	end
	return string.sub(name, 1, cut - 1) .. "..."
end

-- The headshot picture for a user id (Roblox's own thumbnail, the same picture Players:GetUserThumbnailAsync gives,
-- loaded by the image itself with no wait), or nil for a guest or test player without a real id.
function OwnerHeadRules.picture(userId: number): string?
	if userId <= 0 or userId ~= math.floor(userId) then
		return nil
	end
	return `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150`
end

-- Whether slot shows a head: the switch is on, the plots are placed and somebody owns the slot.
function OwnerHeadRules.shows(on: boolean, placed: boolean, hasOwner: boolean): boolean
	return on and placed and hasOwner
end

-- (switch headsWait, issue 4572; Derek 2026-12-25: "other players big heads above their spa are visible during tutorial
-- and its a little distracting so turn that off until the tutorial steps are done (once goals start)") Whether a head
-- is left out for now: the switch is on, it is not the player's own (`own`), and the tutorial still holds the goal
-- card back (`calm`, SettledRules.calm).
function OwnerHeadRules.waits(on: boolean, own: boolean, calm: boolean): boolean
	return on and not own and calm
end

return OwnerHeadRules
