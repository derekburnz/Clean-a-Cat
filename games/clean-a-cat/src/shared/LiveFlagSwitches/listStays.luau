--!strict
-- listStays: (issue 3297; Derek 2026-12-16: "for certain steps like the bow the side menu disappears during it fix
-- that") the wash's tick list stays up through the bow step. bowClear (issue 1958) took the card away for that step
-- because its corner covered the bow's outline on a big cat; with this on the card stays in its small form there
-- (pictures alone, a quarter as wide), and the top line says the step's word. Client only: UI/HUD, UI/HUD/StepList.
-- Needs washChecklist. Off: the card stands down for the bow step, as before.
return { default = "off" }
