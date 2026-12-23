--!strict
-- adventCalm: (issue 4008, Derek 2026-12-22: "the advent days are highlighted weirdly like 24 is highlighted when its
-- not 23 yet") only the advent door that can be opened now is gold; every door still to come, door 24 too, is plain
-- cream with its picture dimmed and a small clock. Look only, on the player's own device. Read by UI/AdventCard
-- (AdventViewRules.paint).
return { default = "off" }
