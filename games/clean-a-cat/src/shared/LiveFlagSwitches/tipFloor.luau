--!strict
-- tipFloor: (issue 2975, late-upgrade-pay.md call 2) the Build catalogue's tip perks (Counter, decor, waiting seats,
-- towel rack) pay at least 1 coin for each full 10% of the perk, so every Counter step is a real coin; pet, pass and
-- Index tip boosts keep today's rule (LatePayRules, SpaService); server only
return { default = "off" }
