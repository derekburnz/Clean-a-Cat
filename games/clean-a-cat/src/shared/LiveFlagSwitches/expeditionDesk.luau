--!strict
-- expeditionDesk (issue 3573; Derek 2026-12-19: "this front desk area of the hotel room sucks rework design make a
-- clear check in area with sign and maybe a semi circle outline like the other stations but for expiditions and red
-- exclamation mark if they are ready to be claimed or slots open to be used"): with hotelExpeditions on, the
-- Expedition Desk is the full size check-in CleanACat_Prop_ExpeditionDeskCheckIn at the hotel lobby's
-- SpotExpeditionDesk (left of the main doorway) with an "Expeditions" sign and a glowing half ring mat, and a small
-- red "!" hangs over it while a crew is back or a crew slot is free with a pet that can go (ExpeditionDeskRules,
-- ExpeditionService, ExpeditionController, ExpeditionDeskController). The small hotel, with no such spot, keeps the
-- old desk. Off: the old desk on the guest mat, no "!".
return { default = "off" }
