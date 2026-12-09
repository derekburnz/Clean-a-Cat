--!strict
-- noBandCoins (issue 2566, Derek 2026-12-09: "stop showing current coin amount in the corner of menus like store
-- when opening"): no window shows the coin chip in its title band (Shop, Looks, crates and the rest); the HUD's coin
-- count is enough. UI/Window's showChip reads it. Client only, no remote or save field.
return { default = "off" }
