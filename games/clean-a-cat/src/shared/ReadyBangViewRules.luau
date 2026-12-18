--!strict
-- ReadyBangViewRules: the one red "!" every town stand wears (issue 2339; cat-cafe-stations.md section 3, Cat Cafe's
-- UI/Components/ReadyBang). It hangs over the stand's sign on the model's BangAnchor attachment (Model-Agent puts one
-- on every stand), on this player's device only, and only while this player has a real reward waiting there: the
-- advent board while today's door is unopened, the Event Booth while its gift or a present waits. It goes the moment
-- the reward is claimed. Pure, so tests/specs/ReadyBangViewRules.spec.luau covers it; UI/ReadyBang draws it.
--   look(on, still)   where it hangs and how it moves: with walkUpStands on, OVER studs over the anchor and a bob of
--                     BOB_STUDS every BOB_SECONDS, still with Reduced Motion; off, the advent board's first plain "!"
--                     (OLD_OVER studs, no bob) as it shipped
--   look(on, still, titled)  (stationLayout, issue 2567) `titled`: the stand wears its floating name, so the "!"
--                     hangs TITLED_OVER studs over the anchor, above the name
--   shows(waiting, tutorialDone)   only for a real unclaimed reward, and never in the first session's tutorial
--   (softMarks, issue 3301; Derek 2026-12-16: "only show the red exclamation marks ... if player is outside spa and
--   make them less big and aggressive should be a nice bonus not something needed to go to")
--   look(on, still, titled, soft)   `soft`: about half the size (SOFT_STUDS), a slow small bob (SOFT_BOB studs every
--                     SOFT_BOB_SECONDS), seen from SOFT_MAX_DISTANCE studs at most, hung lower over the name
--   shows(waiting, tutorialDone, soft, outside)   with `soft`, also only while the player is outside their own spa
--   outside(feet, spa)   whether feet are off the own plot (SPA_RADIUS studs from its pivot; no plot counts as
--                     outside, unknown feet as inside so nothing flashes at join). With `roofed` (doorMarks, issue
--                     3518: whether the own spa's roof is over the player) it decides in place of SPA_RADIUS.
local ReadyBangViewRules = {}

ReadyBangViewRules.ANCHOR = "BangAnchor"
ReadyBangViewRules.NAME = "ReadyBang" -- the BillboardGui's name under the anchor
ReadyBangViewRules.OVER = 2 -- studs over the anchor (Cat Cafe: 2 studs over the sign)
ReadyBangViewRules.TITLED_OVER = 5 -- over the floating name (StationTitleViewRules: 1 over the anchor, 2.4 tall)
ReadyBangViewRules.OLD_OVER = 1 -- the advent board's plain "!" before walkUpStands
ReadyBangViewRules.FALLBACK_OVER = 2 -- studs over the model's top when it has no BangAnchor
ReadyBangViewRules.BOB_STUDS = 1
ReadyBangViewRules.BOB_SECONDS = 2 -- one full bob, up and back down
ReadyBangViewRules.STUDS = 3 -- the badge's size
ReadyBangViewRules.MAX_DISTANCE = 200
ReadyBangViewRules.SOFT_FLAG = "softMarks"
ReadyBangViewRules.DOOR_FLAG = "doorMarks" -- issue 3518: inside the spa means under its own roof
ReadyBangViewRules.SOFT_STUDS = 1.6 -- the calm badge's size
ReadyBangViewRules.SOFT_OVER = 1.2 -- studs over the anchor
ReadyBangViewRules.SOFT_TITLED_OVER = 4 -- just over the floating name
ReadyBangViewRules.SOFT_BOB_STUDS = 0.3
ReadyBangViewRules.SOFT_BOB_SECONDS = 3
ReadyBangViewRules.SOFT_MAX_DISTANCE = 110
ReadyBangViewRules.SPA_RADIUS = 48 -- studs from the own plot's pivot that count as inside the spa (TownGiftRules')

export type Look = {
	over: number,
	bob: number,
	studs: number,
	seconds: number,
	distance: number,
	soft: boolean,
}

function ReadyBangViewRules.look(
	on: boolean,
	still: boolean,
	titled: boolean?,
	soft: boolean?
): Look
	if soft then
		return {
			over = if on and titled
				then ReadyBangViewRules.SOFT_TITLED_OVER
				else ReadyBangViewRules.SOFT_OVER,
			bob = if still or not on then 0 else ReadyBangViewRules.SOFT_BOB_STUDS,
			studs = ReadyBangViewRules.SOFT_STUDS,
			seconds = ReadyBangViewRules.SOFT_BOB_SECONDS,
			distance = ReadyBangViewRules.SOFT_MAX_DISTANCE,
			soft = true,
		}
	end
	local over = ReadyBangViewRules.OLD_OVER
	local bob = 0
	if on then
		over = if titled then ReadyBangViewRules.TITLED_OVER else ReadyBangViewRules.OVER
		bob = if still then 0 else ReadyBangViewRules.BOB_STUDS
	end
	return {
		over = over,
		bob = bob,
		studs = ReadyBangViewRules.STUDS,
		seconds = ReadyBangViewRules.BOB_SECONDS,
		distance = ReadyBangViewRules.MAX_DISTANCE,
		soft = false,
	}
end

function ReadyBangViewRules.outside(feet: Vector3?, spa: Vector3?, roofed: boolean?): boolean
	if feet == nil then
		return false
	end
	if roofed ~= nil then
		return not roofed
	end
	if spa == nil then
		return true
	end
	return Vector3.new(feet.X - spa.X, 0, feet.Z - spa.Z).Magnitude > ReadyBangViewRules.SPA_RADIUS
end

function ReadyBangViewRules.shows(
	waiting: boolean,
	tutorialDone: boolean,
	soft: boolean?,
	outside: boolean?
): boolean
	return waiting and tutorialDone and (not soft or outside == true)
end

return table.freeze(ReadyBangViewRules)
