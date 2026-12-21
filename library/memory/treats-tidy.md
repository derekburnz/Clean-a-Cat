---
name: treats-tidy
description: 7 day treats board present in the wall and pink squares (issue 3726, treatsTidy, PR 3733)
---

Derek 2026-12-21 9:20 AM ET on dev: the wall board's floating present showed inside the wall; "buggy pink squares" on its cards at some angles.

Causes: present BillboardGui sat on the Prompt attachment 0.54 studs off the wall with a camera-space StudsOffset, so the 2.4 stud picture dips into the wall from side or low angles. Pink squares were the model's bare Stamp1..7 parts (plain pink, no paw) shown on taken days.

Fix behind treatsTidy (client only): StudsOffsetWorldSpace = Prompt LookVector * 1.6 + 3.2 up; stamps stay hidden, a Paw icon drawn in the card's top right in the SurfaceGui.

Traps: board model front is local -Z; Card1..7 names exist both as Attachments on the backing part and as Parts in sub-models. No UI gate scene draws this world board, so only a dev look checks it.
