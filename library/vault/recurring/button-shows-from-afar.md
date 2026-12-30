---
name: button-shows-from-afar
description: A world action's button shows or stays on screen from too far away
tags: [vault, recurring, ui, gameplay]
areas: [ui, gameplay]
match: ["too far away", "sticks on screen", "from far away", "walk away", "take button"]
---
# A world action's button shows from too far away

**Area:** ui, gameplay

**Keeps happening:** A screen button for something in the world (Take on a counter cat) shows, or stays, while the player is across the room. A reach that "sounds small" in studs is most of the spa, and a 3D distance to a raised thing (the counter) adds its height.

**Seen:** Issue 3491 (takeNear, 12 and 15 studs, Derek 2026-12-17), issue 3568 (takeClose, Derek 2026-12-19: "take button sticks on to screen too far away"). Nightly: PRs 5315 (2026-12-30).

**Check:** A screen button for a world thing shows only a few steps from it (Take: 7 studs, gone past 9), measured along the floor, and only while the thing is in view. Try it standing at the tub and at the door: no button.

**Who checks:** Author; Review-QA on the PR.

**Why it matters:** Derek has asked twice. A button with nothing near it reads as a bug to a child.

Back to [checks](../checks.md) · [vault home](../README.md)
