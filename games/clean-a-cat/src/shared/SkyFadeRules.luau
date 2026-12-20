--!strict
-- How long the sky and light take to change between the spa's day and the town's night (Effects/Sky).
--   SkyFadeRules.FLAG                  the switch, skySlow (issue 3605), off by default
--   SkyFadeRules.SLOW_SECONDS          the slower fade: Derek 2026-12-19 "the night to day switch too fast fix that"
--   SkyFadeRules.seconds(fade, slow, normal)  pure: the fade length, or nil for an instant change. skySlow wins
--                                      and fades even with skyFade off; else skyFade's normal length; else nil.
local SkyFadeRules = {}

SkyFadeRules.FLAG = "skySlow"

-- The clock runs 9.5 hours (day to night) or 14.5 hours (night to day) in one fade, so 3 s raced the sun across the
-- sky. Ten seconds is a slow dusk or dawn that still ends before a player is far into town.
SkyFadeRules.SLOW_SECONDS = 10

function SkyFadeRules.seconds(fade: boolean, slow: boolean, normal: number): number?
	if slow then
		return SkyFadeRules.SLOW_SECONDS
	elseif fade then
		return normal
	end
	return nil
end

return SkyFadeRules
