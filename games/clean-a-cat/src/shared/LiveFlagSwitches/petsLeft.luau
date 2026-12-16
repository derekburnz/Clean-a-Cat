--!strict
-- petsLeft: issue 3290 (Derek 2026-12-16: "move the pets menu to be one of the 5 buttons making it 6 on the left
-- side"). With hudQuick on, Pets is a button of the quick menu on the left (HUD/SideButtons leftFlag), after Helpers
-- and before Claim, in place of its round icon in the top row (petsIcon) or its tab in the Cats window. The Cats
-- button beside it reads "Index" then ("switch cats to be index for that section"). One way in: the Cats window has no
-- Pets tab then, and with hudDeclutter Looks stays a tab of Pets (UI/init). The menu keeps its own fit rules (three
-- across on a short screen, thumbClear above the thumbstick). Client only. Off: nothing changes.
return { default = "off" }
