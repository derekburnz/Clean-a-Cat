--!strict
-- bestAlways: (issue 3773, Derek 2026-12-21) the Pets window's Equip best button always reads "Equip Best" with its
-- star, never sits greyed on "Best on"; a tap equips the best pets (when anything changes) and shows "Best on" with a
-- tick for 1.5 s, then Equip Best again. Read by UI/PetsWindow. Off by default
return { default = "off" }
