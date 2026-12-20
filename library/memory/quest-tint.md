---
name: quest-tint
description: Quests rows soft blush, not white, on the pink window (issue 3591, questTint, PR 3606)
---
- Derek 2026-12-19 7:50 PM ET: "the white for quests on a very light pink background doesn't mesh to well for quests menu".
- His screenshot showed the old rows (questRows off where he looked).
- Fix behind switch questTint, colours only: row UIGradient "Tint" FFF6F9 to FBDCE7 over white, ink edge kept; picture on a white tile with rose rim E58FAE; done rows stay green. Works with questRows on or off. Not purple, so WarmTheme leaves it.
- Trap: the UI gate SVGs do not apply warmTheme (panel shows cream), so judge colours from a mock, not gate pictures. Mock: shared folder work/3591-quest-tint/.
- Trap: a new switch needs a line in library/_shared/code-map/ or the vault checks fail in prepush.
