--!strict
-- onboardingV4 (issue 4601, shared/OnboardingV4Rules.luau, server/Services/FunnelService.luau): the funnel onboarding_v4
-- in onboarding_v3's place: the same first 25 steps, then every step from the first customer's recap on (the first
-- quest paid, the Helpers window, the Hire tap, the second cat's wash and each Main Quest). Needs cleanFunnels.
-- Analytics only: players see nothing.
return { default = "off" }
