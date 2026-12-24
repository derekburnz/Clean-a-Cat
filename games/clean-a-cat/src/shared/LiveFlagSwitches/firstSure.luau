--!strict
-- firstSure (issue 4234; the pick from the Cat Hotel lesson's end report, issue 4202, taken on Derek's standing "go
-- with recommendations", 2026-12-23): needs hotelExpeditions. While a save holds no expedition win, its next crew on
-- the first expedition (Garden Patrol) cannot miss. The server marks that crew as it leaves (Crew.sure, kept in the
-- save with the crew) and a marked crew succeeds at collect without a roll; one sure crew at a time. The window shows
-- what the server will do: 100% with one pet or more, "+100%" on each pet, and Auto fill picks the one lowest pet
-- (ExpeditionRules.sureNext, chanceFor). The bonus reward roll is unchanged. Off: every crew rolls its chance, as
-- before; a crew already marked still wins.
return { default = "off" }
