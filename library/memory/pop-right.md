---
name: pop-right
description: Crate popups right crate, solid card, not over the opener (issue 3892, popRight, PR 3947)
---
- From the 2026-12-22 Studio bug run (findings 15, 19, 20, 30).
- Cause of wrong and blank pictures: ToastRules.pictureOf only looked at the notice's words; an icon the server sent was used only when it was a cat or pet portrait. With popRight a "Crate..." icon wins on a crate notice, else the words name the kind, and any named icon is the fallback.
- "You got a crate! Open it in Pets" is skipped while Crate or CrateShelf is open, and closed if one opens under it.
- Gold crates still show the plain crate's picture until gold pictures are uploaded.
- UI/init is near 200 locals: new helpers went on the `pops` table.
