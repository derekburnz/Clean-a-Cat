--!strict
-- cleanFunnels: the funnel set for the real game (issues 2356 and 2304), modelled on Catch a Cat Cafe's newest:
-- FunnelService sends onboarding_v3 (every opening and first wash beat, then the player path) and playtime_v3 (play
-- time to 12 hours), and the side by side copies onboarding_v1, the Onboarding funnel of onboarding_v2, playtime_v1,
-- playtime_v2, wash_v1 and return_v1 send nothing (Telemetry, FunnelService). Off: the old set as before.
return { default = "off" }
