---
name: empty-doors
description: Empty spa look (issue 3317, switch emptyDoors, PR 3338): shut doors and Empty sign, design, traps
---
# Empty spa look (issue 3317, switch emptyDoors, PR 3338)

Derek 2026-12-16, with a picture of the "Waiting for owner" signpost and the cat on a mat: "no need to show this same thing on everystore just maybe have the doors closed with a empty sign".

Design (my pick, not confirmed by Derek yet):
- With `emptyDoors` on, every plot nobody has shows the spa's own glass doors shut (`CleanACat_Prop_GlassDoors`, reused, never slides) and a small hung sign `CleanACat_Prop_EmptySign` with the word "Empty".
- The closed spa (`closedSpa`) keeps its drawn curtains; its half shutter, mat and sleeping cat are now the child Model ending `_Step`, which the game leaves out. No waiting signpost (`waitSign` yields).
- Client only, a look. Plots are given by the server on join, so no claim code changed.
- Code: `StreetDressRules`, `StreetDressController` (checks every 3 s), `WaitingSignRules.on`.

Traps met:
- The exporter shrinks a face within 0.015 studs of another colour's face: the cord's front was 0.005 from the knob's and came out half as deep. Keep layers 0.03 apart.
- A partial build with `--no-fbx` leaves stale FBX files; build without it before the PR, and `pr_qa.sh` needs `GAME_REPO=<repo>` and `QA_WITH="Layer=Base"` on a cloud thread, plus deleting the local `pr<N>` branch to see a new head.
- The sign's word is a SurfaceGui, so the render sheet paints it in (`library/areas/model/tools/empty_doors_sheet.py`).

Open: not seen in Studio or on dev yet (word size, game light). Sheet: shared folder `work/3317-empty-doors/`.
