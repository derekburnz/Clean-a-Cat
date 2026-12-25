# Model traps: the checks, flicker and floating parts

Read when a check fails, or before you say nothing floats and nothing flickers. Commands run from the blender folder unless the path says otherwise. Add a new trap on the page it fits, and only if a thread would trip on it again.

**Floating**
- **For "nothing floating" run `python3 library/areas/model/tools/grounded.py <Name>`** from the repo root (issue 2343). It walks the exported Parts up from the ground and names any that nothing holds. The qa check's "floating" test passes two pieces that touch only each other.
- **A foot set a hair over the floor is loose** (issue 2461). `grounded.py` counts parts within 0.005 as touching. Sink feet 0.01 into the floor, under its checks and borders, so no plane is shared.
- Hang plates and signs on cords or a neck that reaches what holds them, and tie a front tape's ends back to its posts.
- **A flat piece on a round body must reach into it.** At half width w the curve is r - sqrt(r*r - w*w) behind the front line, so a plate that stops at the front line hangs off the curve at its ends.

**Flicker: what the checks miss**
- **The qa check counts hidden faces too.** Flat pieces that all start at one depth inside a board share a back plane and fail as z-fighting. Give each layer its own depth. `python ../../../library/areas/model/tools/qa_pairs.py <Name>` prints each pair's objects, facing and place (issue 2344).
- **It calls two faces one plane up to 2.5 degrees apart.** A bow's wing at 20 degrees fought a block at 22.5.
- **A part over the middle of an overlap does not hide the rest of it** (issues 3760, 3766). `rbx_zfight` keeps such a pair when 0.05 square studs or more shows. For the slivers under that run `python3 ../../../library/areas/model/tools/zfstrict.py <Name>` (report only).
- Keep a slat or rail's face out of any other piece's face: end it at the post, not 0.02 into it, or `unfight` moves it into the plane behind.
- **The export moves faces that would flicker, and that can bury a layer.** `rbx_zfight.unfight` lifts a face within 0.015 studs of another colour's face to 0.03 in front of it. Space layered flat pieces 0.03 apart yourself (`travel_stall._on_hood`), and look at the Part render, not the Blender one.
- **A worn piece's own flicker hides when it is checked alone** (issue 3048). `rbx_zfight.py` skips a face pointing down within 0.05 of the ground, where an outfit has its whole underside. Check worn pieces dressed: `accessory_fit.py` (every outfit on every pet by default).
- Turn neck pieces off the pet's axes (`outfits.NECK_TILT`) rather than nudge sizes, which only moves the clash to other pets.

**Flicker: shapes that share a plane**
- **Flat picture pieces that end on one line share a side plane.** Let one overhang or stop short by 0.02 or more, and give each layer its own front and back depth (`leaderboards._flat`).
- **A part that stands in another shares its underside plane** when both start at one height, such as a post and its foot. Start the inner one a little inside the outer.
- Pieces in a sagging cord overlap at each joint: make every other one slimmer across.

**Checking a pair**
- **A layer that stands on another model** is checked with it: `rbx_zfight.py --only <Layer> --with <Base>` and `grounded.py --with <Base> <Layer>`. `grounded.py` takes an area's lowest point as the ground, which is far under the floor when hills are sunk in it.
- **A piece the game pivots to a marker** (a back door, the hotel) is not in its plot's frame, so `--with` says nothing about it. `tools/placed_check.py <Plot> <Asset>@<Spot>` moves it to the marker, read in its parent Part's frame, and runs both checks (issue 2325).
- Give a wall piece's backs other depths in the wall than the plot's own trim (0.02 against 0.04), or the two meet in one plane at the seam.

**Rendering**
- **Coplanar faces render black** in a path tracer. A squashed sphere may collide as a box. Transparent parts may not show in a cut-out render.
- **The qa skill's `review_shots.py` needs a GPU,** which a cloud thread lacks. Draw the Part model with `rbx_render.py` (Cycles on the CPU). One random colour a part shows a loose piece as well.
