--!strict
-- noBandCoins (issue 2566, Derek 2026-12-09: "stop showing money in corner of every menu (only when needed)"): only
-- the windows where coins are spent (Build, Supplies, Helpers, Hotel, Stall) show the coin chip in their title band;
-- the Shop, Looks, crates and the rest show none. UI/Window's showChip reads it. Client only, no remote or save field.
return { default = "off" }
