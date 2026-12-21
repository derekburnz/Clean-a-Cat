---
name: z-rest
description: Sleep Z's on resting cats only, never in crates; dozing hotel guests (issue 3698, zRest, PR 3703)
---
- Derek 2026-12-20: "make sure sleeping / resting cats still have z's but work properly and not while inside crates".
- Cause: sleepStill (3279) only hid Z's while a crate moved or was hidden; a set down or held crate got them back after 1.2 s. Hotel bed guests (hotelLife) are stroll copies CatMotion never draws, so no Z's.
- Fix (switch zRest, client only): SleepZ.crated (Idle "carrier" mark, or ancestor named Carrier, CleanACat_Prop_Carrier*, CleanACat_Fx_CounterCrate) blocks Z's; zRest also runs sleepStill's hidden and moving checks. Z cloud build and draw moved to Effects/ZCloud; HotelStroll.stayZzz draws it over a bed doze after 1.5 s, gone at once on getting up.
- Limits: doze guest's eyes stay open (head is down). Not seen in Studio.
- Traps: luau-lsp wants `at ~= (Workspace :: Instance)`; a forward-declared typed local table needs `field = nil :: T?` for new optional fields. StyLua lives at /root/.cache/cleanacat-tools/stylua-2.1.0/stylua after prepush; run it on src only (tests/specs has unformatted files CI does not check).
