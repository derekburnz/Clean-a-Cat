---
name: index-keep
description: Index redraws build only what changed (issue 4285, switch indexKeep)
---
- Issue 4285, from the build caps of 4273 (not a new report by Derek). Switch indexKeep, needs indexOneList and indexQuick. No look change.
- Before, per round of two redraws at phonedev: new stamp 2,808 pieces, tab taps 1,802. After: 190 and 40; an open 0. Caps in leakcheck.luau lowered to 210, 50 and 10.
- How: UI/IndexTabs keeps each tab's headers, cards and legend buttons, hidden and renamed "Kept" while another tab shows; IndexKeepRules keys say what changed. A field a card newly draws must be added to its key there, or the card shows old.
- A pet and a cat can share a name (Starcoat), so cards are kept per tab, never by id alone.
- Gate scene IndexKeep compares kept against fresh drawn, piece by piece: a pattern to copy for the Build, Snow Globe and Market issues (4286 to 4288). Traps: the shim's Color3 has no tostring, compare R, G, B.
- analyze.mjs --tests (strict types in prepush) is stricter than check.sh: run it alone before a long prepush.
