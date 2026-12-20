---
name: station-ring-broken
description: A town or spa station's ring does not open its window on walk-up, or the window stays after walking off
tags: [vault, recurring, gameplay, ui, model]
areas: [gameplay, ui, model]
match: ["open their menus", "circle doesn't work", "circle does not work", "walked away from the circle", "walk away from the circle", "ring does not open", "stand does not open", "stands not opening"]
---
# A station ring does not open or does not close

**Area:** gameplay, ui, model

**Keeps happening:** A station is built or moved and its ring is never walked in a running spa: a state check blocks the open (the carried cat rule, issue 3309), the ring is off centre (issue 3527), or the window stays open after the player leaves. The UI gate and the navigation crawler never start the walk-up controller, so the checks stay green.

**Seen:** Derek 2026-12-16 on live "none of the stands actually open their menus" (issue 3309, ringDoorCat); ring pictures off centre (issue 3527); 2026-12-19 "whats new menu popup should go away if walked away from the circle" (issue 3569, boardLeave) and "free pet circle doesn't work".

**Check:** For a new or changed station: it has a sign, a semicircle ring in front, and in a play test (or the walk-up harness) the window opens when the character steps on the ring with a cat waiting at the door, and closes when it steps off. A small red "!" shows only when something is ready.

**Who checks:** Author; Review-QA (fail).

**Tool wanted:** the walk-up harness (memory `stands-walk-up`: builds each station, moves a character onto and off each ring, reads `UI.isOpen`) as a cloud check over every station. Filed as a tools issue (see checks.md line).

**Why it matters:** Stations are how a player reaches every side feature; a dead ring hides the feature.

Back to [checks](../checks.md) · [vault home](../README.md)
