---
name: save-mark-in-cleaned-table
description: A new save field put inside a table that an older server rebuilds, so the field is wiped while old servers run
tags: [vault, recurring, gameplay]
areas: [gameplay]
match: ["old server", "older server", "drops unknown keys", "rebuilds", "once-ever mark", "cleaned table", "writes that cleaned table back"]
---
# A save mark an old server wipes

**Area:** gameplay

**Keeps happening:** A feature keeps its once-ever mark (gift taken, free item taken) as a new key inside a save table that already has a `clean` function, such as `bellsGacha.gift` or `goalMore.free`. Servers on the build before it are still running after every publish. Their `clean` rebuilds that table from the keys they know and writes it back, so the mark is gone and the player can take the once-ever thing again.

**Seen:** PR 3782 (globeGift, 2026-12-21) and PR 4218 (marketFree, 2026-12-24), both sent back by Review-QA and fixed the same way. Nightly: PRs 4784, 4789 (2026-12-28).

**Check:** A new save field goes at the top level of the save, as its own key in `SaveSchema.luau`. An old server leaves a top-level key it does not know alone. Never add a key to a table that a rules module's `clean` rebuilds, unless that `clean` has kept unknown keys since before the last live push. The PR body says what a server one build older does with the field.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** A once-ever gift given twice is free Robux value, and it only shows on mixed servers, which no test place has.

Back to [checks](../checks.md) · [vault home](../README.md)
