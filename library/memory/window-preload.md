---
name: window-preload
description: Window pictures preloaded after join (issue 3649, windowPreload, PR 3660): gate cause, fix, limits
---
- Coordinator 2026-12-20: fix the 18 windows the loadsin check (issue 3594) lists, one shared idle preload.
- Key finding: most of the 18 were a gate timing gap. The UI gate never set ReplicatedStorage LiveFlagsRead, so LiveFlags.waitForRead held UI/Preload's join batch (all Icons + 48 cats) for its 8 s virtual wait, past the window watch's join snapshot (~6.1 s). PR 3660 sets LiveFlagsRead before setup in uigate.mjs (as on a device). With that alone only Crate, Crates, Hotel, Pets (portraits past the first 48, PetWhole_) and TownMap stay cold at a06dev.
- Fix, switch windowPreload: 1 s after the join batch, every other clean portrait (no _Dirty), then PetWhole_, 24 a batch 0.1 s apart (PreloadRules.windowList), plus Players' Town map faces (PreloadRules.face, also used by TownMapCard) and later joiners'.
- Allow list: CrateShelf line removed; new TownMap line (scenes use made-up owner ids, not players in the server).
- Queue draws dirt level faces: Preload.cats (called from UI.setQueue) fetches the waiting cats' faces as the line changes. QueueHearts allowed (scene sets the line as it opens).
- PR 3660 merged 2026-12-20 1:47 AM ET. Full gate at six dev sizes: loadsin left only on allowed lines; the LiveFlagsRead change moved no other finding. Red jobs then were main's own (LooksEasy chips, TabFill at fire7dev/ipadminidev, notchphone closecoins and recap scenes). iPad mini CatPass still grows 3 pictures after open (lazy fill, not preload). Not yet seen on dev.
- Debug method used: temp hack in ui-shim countShown to log cold ids per scene (COLD lines); maps ids back via grep in PortraitIds/Icons. A full local --devstate a06dev run took over 60 min with 2 parallel runs; use the dispatched CI run.
- Limit: preload only downloads; first draw still 0.2 to 0.3 s decode (shelfReady warms Crates only).
