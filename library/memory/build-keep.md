---
name: build-keep
description: Build window keeps its drawing, 752 to 39 pieces an open (issue 4286, buildKeep)
---
Issue 4286, switch buildKeep (off, on in dev by itself), client only, PR 4330 (merged 2026-12-24 2:34 PM ET). No look change. Not seen in Studio or on dev when written.

- redraw still runs whole (places, sizes, scroll); tab row, Spa Level bar or card and each row are kept by key and built again only when the key changes. Keys: shared/BuildKeepRules. Kept pieces: UI/BuildKeep. Everything drops when the screen, width, text size or any LiveFlag_ attribute changes.
- Not kept: the Tub tab's cards (drawn whole on that tab).
- Leak check cap BuildOpen 830 to 50.

Traps:
- A kept piece outlives several layouts: any `lay` style function must set every property in every branch. BuildSide's "tiles" raised the marks' ZIndex and "lines" never put it back; the scene passed alone and failed only after an older Build scene. Run a keep scene after others, not only alone.
- New look inputs for a row that are not fields of the row (a module's own state) must be added to `marks` in BuildWindow.keptRow, or the row stays stale.
- Comparing a kept window with one drawn whole: TextInk's outline thickness and plugs differ by a px between any open and any refresh, so leave them out.
- 172 scenes reach BuildWindow: about 15 minutes per group of 17 at one dev size with four groups side by side.
