--!strict
-- tabWords: (issues 3922 and 3883, with windowTabRow) every tab of a window's tab row keeps its word beside its
-- picture. The row always starts beside the window's round badge, so it stands in one place on every tab, tighter pills
-- come before pictures alone, and it is laid again when the band, the badge, the coins or the X change its room. Derek
-- 2026-12-22, over the Upgrades window's three round pictures: "can put quick text with these tabs inside upgrades
-- menu". Client only (UI/WindowTabs); off by default
return { default = "off" }
