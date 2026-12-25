--!strict
-- How long the sky and light take to change between the spa's day and the town's night (Effects/Sky).
--   SkyFadeRules.FLAG                  the switch, skySlow (issue 3605), off by default
--   SkyFadeRules.SLOW_SECONDS          the slower fade: Derek 2026-12-19 "the night to day switch too fast fix that"
--   SkyFadeRules.seconds(fade, slow, normal)  pure: the fade length, or nil for an instant change. skySlow wins
--                                      and fades even with skyFade off; else skyFade's normal length; else nil.
--   SkyFadeRules.STILL_FLAG            the switch, starsStill (issue 4581), off by default
--   SkyFadeRules.HIDDEN                the Sky values that hide the stars and moon while a fade runs the clock
--   SkyFadeRules.MOON_SECONDS          how long the moon takes to come out once the clock stands still
--   SkyFadeRules.splitSky(goal)        pure: a look's Sky goals as two tables, the ones to ease during the fade and
--                                      the star and moon ones to set after it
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

-- Derek 2026-12-25: "The stars in the sky shifting super fast look weird." The stars and moon turn with the clock,
-- about 140 degrees in one fade, and easing StarCount changes the star field on every frame.
SkyFadeRules.STILL_FLAG = "starsStill"
SkyFadeRules.HIDDEN = table.freeze({ StarCount = 0, MoonAngularSize = 0 } :: { [string]: number })
SkyFadeRules.MOON_SECONDS = 2

function SkyFadeRules.splitSky(goal: { [string]: any }): ({ [string]: any }, { [string]: any })
	local during: { [string]: any } = {}
	local after: { [string]: any } = {}
	for name, value in goal do
		if SkyFadeRules.HIDDEN[name] ~= nil then
			after[name] = value
		else
			during[name] = value
		end
	end
	return during, after
end

return SkyFadeRules
