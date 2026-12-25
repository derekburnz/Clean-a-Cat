# Model traps: stands, signs, boards and screens

Read for a town stand, a sign, a board or anything with a Screen or words on it. Add a new trap on the page it fits, and only if a thread would trip on it again.

**Stands**
- **A stand that must block players gets one invisible `_Barrier` box,** not solid parts (`codes_stand.py`). Add the asset to `NO_QUERY_BARRIERS` in `rbx_export.py` so the camera and taps pass through. Start the box a little off the ground, or its underside shares the ground's plane and the qa check fails.
- **A client prop under Workspace with `CanQuery` off is invisible to part queries,** so a view that hides clutter by query keeps it.
- **A door or lid that turns is its own object with its origin on the hinge** (`finalize(..., location=hinge)`). Give it a strap that reaches the frame, or it touches nothing when shut (`advent.py`).
- **A keeper that stands on the stand's own pieces:** `stand_cats.keeper(..., step=None)` builds no step, and `stand_cats.top_for(spec, feet)` gives the `top` to pass (`feedback_stand.py`).
- **A pad on the town square that reaches the ring road** lies across its curb, 0.08 over the square: make the pad 0.12 high. Name it `_WalkCircle` (the exporter's walk-in circle) and its picture `_RingIcon_Decor` (taps pass through).
- A stand's sheet can reuse `tools/codes_sheet.py`, as `tools/feedback_sheet.py` does.

**Words and screens**
- **`RB.text` reads along +X,** which is right to left for a player in front of a stand. Pass `right=(-1, 0, 0)` and start at the word's +X end (`codes_stand._sign`).
- **A Screen with buttons:** keep the `_Barrier` behind the Screen's front face, so nothing stands between a tap and the SurfaceGui (`leaderboards.py`).
- **Add up the drawing's height before you keep an old face's size** (issue 2347). When the code draws at a fixed number of pixels a stud (`BoardController`: 90), the Screen's size in studs is the drawing's size in pixels. The first Ideas board had 263 px for a drawing of up to 426.
- **Cat Cafe builds some boards at twice their drawing** (`thanksboard.py` `SCALE = 2.0`). Port from the 1x numbers. On the contact sheet draw theirs smaller beside the same customer, with one tile at true sizes (`tools/ideas_sheet.py`).

**Flat shapes**
- **Build a flat flag, gem or wedge that faces the counter from `Builder.fan` triangles stood up,** not a pyramid turned about its upright, which came out as crossed slabs (issue 3073).
- Two triangles of one outline share a face where they meet and fail the qa. Let one reach 0.02 into the other, cut to the outline, with another thickness (`overheads.Diamonds._kite`).
- A layer on a hanging disc or star is a smaller, thicker piece through it, so one Part shows on both faces.
