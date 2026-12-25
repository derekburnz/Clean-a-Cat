---
name: wash-tidy
description: Wash screen fixes from the 2026-12-22 bug run (issue 3893, washTidy): Dry picture, bow, Give up, quest coins line
---
- From the Studio bug run of 2026-12-22 (findings 14 and 32). One off switch washTidy, client only. Not seen in Studio when written; the gate draws no real pictures.
- Empty Dry picture: Preload fetched the wash pictures at join but nothing kept them drawn, so the first use drew late (read from code, not measured). Preload.warmWash keeps them drawn on a tiny layer for the visit. A new wash step's picture goes in WashTidyRules.PICTURES.
- Dry took over the Bow row because StepList had no dry row; now it gets its own (MAX_STEPS 8, 36 px rows on phones or the list meets Give up at 705 x 338).
- Pale bow: bowShow's yellow Highlight fill (0.45) on a cream stand at scale 1. Now light glow 0.35, bow about 1.5 studs wide at every tier, berry brown stands.
- Give up over the tub on touch: it kept right of the thumbstick zone though walking is paused in the wash view. Now the real corner while paused (thread's pick).
- Quest coins with no message: the notice did show, under the recap card, for 3 s. It now waits until the recap closes.
