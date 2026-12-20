---
name: world-button-reach
description: An on-screen button tied to a world thing (Take, a prompt) shows from too far away or stays after the player walks off
tags: [vault, recurring, ui, gameplay]
areas: [ui, gameplay]
match: ["too far away", "sticks on to screen", "stays on screen", "only when close", "show only when"]
---
# An on-screen world button shows from too far away

**Area:** ui, gameplay

**Keeps happening:** The show distance is set in 3D studs from the player's root, and set roomy, so in the small spa the button shows from most of the room.

**Seen:** Take button (issue 3296, takeButton); buttons tied to a world thing show only when close (Derek 2026-12-17, issue 3491, takeNear at 12 studs); said again 2026-12-19 "take button sticks on to screen too far away" (issue 3568, takeClose: 7 studs to show, 9 to hide, measured flat).

**Check:** Show within a few steps (about 7 studs, height ignored) and hide a little further (about 9), so it does not flicker at the edge. Try it in the room: from the tub and the door it is gone. Put the numbers in the shared rules module with a spec.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** A button that follows the player around the room covers play and makes the screen busy.

Back to [checks](../checks.md) · [vault home](../README.md)
