# Model: Blender models, areas, icons and store pictures

One job: build or fix one `model` or `store-art` picture issue with the Python generators, pass the five checks and the image gate, merged and seen on dev.

## Inputs
- Working: the issue, `docs/art/style-guide.md` (the state of every model), the generator for that family in `assets/clean-a-cat/blender/`.
- Reference, always: skills `asset-pipeline`, `blender-core` (routes to the other Blender skills), `blender-asset-qa`. The whole Blender skill package (github.com/EL4CTEO/blender-skills, copied into `.claude/skills/`) is REQUIRED on every model issue (Derek, 2026-12-08: top quality models are a main focus); a model thread may run on a higher model.
- Quality reference: Derek's own Catch a Cat Cafe repo (github.com/derekburnz/Cat-Cafe, public; `git clone --depth 1 --filter=blob:none --sparse https://github.com/derekburnz/Cat-Cafe.git` then `git sparse-checkout set assets/cat-cafe/blender`): cats.py, shopcats.py, npc.py, street.py, townbuildings.py, areakit.py, plot.py, leaderboards.py. It is his own game and models: copy designs and construction freely.
- Reference, by kind of work: export to Roblox `blender-to-roblox`; too heavy `blender-game-optimization`; UVs `blender-retopology-uv`; rough concepts `concept-visuals`; free assets `find-resources` and `roblox-creator-store-security-audit`; store pictures `roblox-publishing-discovery` and `library/areas/growth/playbooks/home-recommendations.md`; any picture for upload `library/areas/review-qa/image-gate.md`. Check derekburnz/Roblox-Asset-Library first (`asset-library-reuse.md` here).

Do NOT load: Luau beyond the code that places the model, other areas' folders.

## Owns
`assets/clean-a-cat/{blender,exports,rbx}/`, `docs/concepts/clean-a-cat/`, `docs/art/style-guide.md`.

## How the pipeline works
- Models are Part-built `assets/clean-a-cat/rbx/*.model.json` written by Python generators (no mesh uploads); Rojo makes them `ReplicatedStorage.Assets`. Names `CleanACat_<Category>_<Name>`.
- Blender in a cloud thread: no app; Python 3.13 venv with `pip install bpy==5.2.4 numpy pillow`. Run generators from `assets/clean-a-cat/blender`: `python build_all.py --only <Fragment> [--render] [--no-fbx]` (a full build takes about 11 minutes).
- A partial build leaves `exports/manifest.json` and `exports/gates.md` alone: add the manifest rows by script (1 space indent) and rewrite the report with `gates.write_report('../exports/gates.md', manifest, ROOT)` after `import bpy`.
- Reading a model file: the root has no `name` (the file name is the name); a part's place is `properties.CFrame.CFrame.{position,orientation}`; attributes are typed (`{"Vector3":[x,y,z]}`, `{"Float64": n}`).
- In-game pictures go through Review-QA's image gate, then `upload-asset.yml` under the group. Store art is Derek's to upload (files to drag in: `store-art/`, newest `picked-` folder). Studio looks go through Sync-Agent.

## Check
Five checks after every build: build log has no FAIL, `gates.md` shows 0 FAIL, `rbx_zfight.py` prints only clean lines, `rbx_bowfit.py` ends "every bow clears", and `python3 library/areas/model/tools/grounded.py <Name>` ends "every part is held" for each changed model (a layer on another model: `--with <Base>`, and name the base in the PR body); flat figures also `flat_gate.py`. An old model that was already loose on main may stay loose but not get worse. A render sheet with a character for scale, saved as a file. Then Review-QA, which runs `library/areas/review-qa/tools/pr_qa.sh` on every model PR (Blender QA on changed FBX files, grounded.py on changed `.model.json` files; issue 2462). A set change that moves a gameplay spot needs a paired gameplay PR.

## Art rules
- Style: Bubble Pastel colours on blocky chibi shapes, flat colours, no textures. Original IP only; no placeholder characters in any render.
- Every render shows scale with one of our characters. Models solid from every reachable side; areas roomy (tight gaps trap players and cameras).
- Key subject big: check pictures at about 150 px wide and icons at 48 px. Never crop the main character. Pictures promise only what the first minutes show. Three words at most on a picture; never "free".
- Derek's eye: round cheeks, no bars beside the eyes, nothing small standing out past a cat's outline, bows on the head's top corner at the cat's left, tipped (smaller for head-piece cats, spot per cat in `props.BOW_OWN`). No big bow where he did not ask.

## Known traps
- **The image gate is stricter than "no hands":** no upright rounded body with a knob on top, no large pink or skin-toned field (an upright pink pump bottle failed, a squat mint tub passed). Pick low, wide or boxy silhouettes; check the black silhouette.
- **User-owned uploads do not load in a group-owned game,** and fallback art hides it. Upload under the group, check the id loads on dev.
- **Uploaded pictures do not follow the models.** After a face or colour change, render and upload every picture that shows it again.
- **A posed cat is not a cat at rest.** A "model looks wrong" report is often code that measured a posed cat (`CatMotion.atRest`). Measure the model files first.
- **Walking figures are flat** (issue 1579): one Model of loose anchored parts with `Piece` attributes and `Joint<Piece>` Vector3 points on the root; no child Models, welds or motors (`rbx_export.flatten`).
- **A round shape is the dearest:** a Ball about 430 triangles, a Cylinder 90, a Block 12. Blocks for thin poles, cords, bulbs, far trunks; wrong for tree crowns and flower heads (PR 1695 read badly).
- **Instance counts cost phone load time.** A tapered shape or ring can export as several parts; keep server-only pieces out of client downloads.
- **A new asset family registers in several places** (checks, collision list, build); miss one and the checks pass against nothing.
- **Moving a set piece moves a gameplay spot** (`plot.py` `TUBS_BACK` with `SpaLayout.luau` `BIG_SPOTS` in one PR). Renames or pivot changes break animations: tell the motion-fx issue.
- **A Blender look is not a Roblox look.** Measure fits on the exported Part models; get a Studio look before calling a fit good.
- **A client prop under Workspace with `CanQuery` off** is invisible to part queries, so a view that hides clutter by query keeps it.
- **Generated files clash on merge** (manifest, gate report): merge main, take main's header, put your rows back. Revert files that only changed by timestamp.
- **A character in a picture floats unless it is stood on the ground found under it:** a model's lowest point is not its pivot and the ground is not one height. Cast a ray down at its spot and put its lowest part there (`event_picture.py` `stand`, with a foot gap check); look level or a little down at characters, a wide lens from the floor distorts them (Derek, 2026-12-08). Outfits go on pets the way `Spa/PetOutfit.luau` does.
- **Coplanar faces render black** in a path tracer; a squashed sphere may collide as a box; transparent parts may not show in a cut-out render.
- **Roblox asset names have a length limit:** pass a short name on upload.
- **The qa check's "floating" test passes two pieces that touch only each other.** For "nothing floating" run `python3 library/areas/model/tools/grounded.py <Name>`: it walks the exported Parts up from the ground and names any that nothing holds (issue 2343).
- **The qa check counts hidden faces too.** Flat pieces laid on a board (a sign's picture) that all start at one depth inside it have their backs in one plane and fail as z-fighting; give each layer its own depth. To find a pair, copy the check's loop and print each pair's place (a model with 400 pairs had six causes).
- **A new prop's manifest row and gate report after a partial build:** `python ../../../library/areas/model/tools/manifest_row.py <Name> [--render]` from the blender folder (issue 2340).
- **The qa skill's `review_shots.py` needs a GPU (Workbench, EGL), which a cloud thread lacks.** Draw the Part model with `rbx_render.py` (Cycles on the CPU) instead; one random colour a part shows a loose piece as well.
- **The export moves faces that would flicker, and that can bury a layer.** `rbx_zfight.unfight` lifts a face that lies within 0.015 studs of another colour's face to 0.03 in front of it. A stitched edge 0.01 over a canvas was lifted over the patch drawn on it, so every patch came out the edge's colour. Space layered flat pieces 0.03 apart yourself (`travel_stall._on_hood`), and look at the Part render, not the Blender one.
- **To find the qa check's z-fight pairs:** `python ../../../library/areas/model/tools/qa_pairs.py <Name>` from the blender folder runs the check's own loop and prints each pair's objects, facing and place (issue 2344: 215 pairs had 14 causes, all found in two runs).
- **A stand that must block players gets one invisible `_Barrier` box,** not solid parts (`codes_stand.py`): add the asset to `NO_QUERY_BARRIERS` in `rbx_export.py` so the camera and taps pass through, and start the box a little off the ground so its underside is not in the ground's plane (the qa check fails faces in one plane, hidden ones too).
- **`RB.text` reads along +X,** which is right to left for a player in front of a stand: pass `right=(-1, 0, 0)` and start at the word's +X end (`codes_stand._sign`).
- **A door or lid that turns is its own object with its origin on the hinge** (`finalize(..., location=hinge)`); give it a strap that reaches the frame, or it touches nothing when shut (`advent.py`).
- **Flat picture pieces that end on one line share a side plane.** On a crest or sign, a tile whose edge lines up with the tile under it (an awning as wide as its wall, a door down to the wall's foot) has a side face in the other's plane where their depths overlap, and the qa check fails it. Let one overhang or stop short by 0.02 or more, and give each layer its own front and back depth (`leaderboards._flat`).
- **A part that stands in another shares its underside plane** when both start at one height (a post and its foot, a lamp post and the soil): start the inner one a little inside the outer.
- **A sleeping cat on a prop** is `loaf.build_sleep(<cat>)` renamed to the prop's own names, turned and baked in place (`leaderboards._sleeper`). Its head is tipped nose down, so from the side it reads as blocks: turn the head family a quarter about the upright through the head's middle so the face looks at the players.
- **A layer for a finished asset (a winter dress) is built from that asset's exported Part model,** not from its generator's numbers: `winter_dress.read(<Asset>)` gives the parts in the Blender frame, and `gates.SUPPORTS[<Layer>]` puts the asset in the scene for the qa. In `build_all.py` such a module goes last. Check the pair with `rbx_zfight.py --only <Layer> --with <Asset>` and `qa_pairs.py <Layer>` (it adds the support), and look for loose parts with `grounded.py --with <Asset> <Layer>` (issue 2365).
- **Snow laid by rule meets planes you did not draw:** a slab sunk into a thin sheet lands on the underside of a patch sewn on it, slabs side by side share end planes, a bar as wide as the rail under it flickers. Vary thickness, sink and overhang from slab to slab and keep 0.04 or more proud of what is under (`winter_dress.snow_caps`).
- **The qa calls two faces one plane up to 2.5 degrees apart:** a bow's wing at 20 degrees fought a wreath block at 22.5. Pieces in a sagging cord overlap at each joint, so make every other one slimmer across.
- **A piece that belongs to a spa tier goes in a child Model with the tier in its name** (`_Show_Tier2_...`), in a layer too: the awning comes with tier 2, so snow on it would hang in the air over a tier 1 front.
- **A Screen with buttons:** keep the `_Barrier` behind the Screen's front face, so nothing stands between a tap and the SurfaceGui (`leaderboards.py`).
- **A keeper that stands on the stand's own pieces** (parcels, a crate): `stand_cats.keeper(..., step=None)` builds no step, and `stand_cats.top_for(spec, feet)` gives the `top` to pass for feet at that height (`feedback_stand.py`).
- **A flat piece on a round body must reach into it:** at half width w the curve is r - sqrt(r*r - w*w) behind the front line, so a slot or plate that stops at the front line hangs off the curve at its ends (Cat Cafe's post box did).
- **A pad on the town square that reaches the ring road** lies across its curb (0.08 over the square): make the pad 0.12 high. Name it `_WalkCircle` (the exporter's walk-in circle, as `_CodesCircle`) and its picture `_RingIcon_Decor` (taps pass through). A stand's sheet can reuse `tools/codes_sheet.py` (`tools/feedback_sheet.py`).
- **A Screen's size in studs is its drawing's size in pixels** when the code draws at a fixed number of pixels a stud (`BoardController`: 90). Before keeping an old face's size, add up the drawing's height from the view's code: the first Ideas board's face was 263 px tall for a drawing of up to 426 (issue 2347).
- **Cat Cafe builds some boards at twice their drawing** (`thanksboard.py` `SCALE = 2.0`, 31 studs tall): port from the 1x numbers, and on the contact sheet draw theirs smaller beside the same customer with one tile at true sizes (`tools/ideas_sheet.py`).
- **An area's phone cost is what Roblox draws, not its part or FBX count** (issue 2324): a Ball or squashed ball is about 430 triangles, a Cylinder 90, a Block 12, a wedge 8. Count the shapes in the model file before and after. A ring of 24 to 36 blocks becomes two stacked round plates (each smaller and 0.03 higher); trunks and posts are blocks; a tapered cylinder is two or three Cylinders.
- **A layer that stands on another model** (the winter town on the town ring) is checked with it: `rbx_zfight.py --only <Layer> --with <Base>`, and `grounded.py --with <Base> <Layer>`. An area with hills sunk in the ground has its lowest point far under the floor, which is what `grounded.py` takes as the ground.
- **A flag or bulb on a sagging cord hangs from the cord's straight pieces,** not from the curve they follow: between two knots the bar is under the curve and the piece floats (`town_kit.bunting`).
- **A piece the game pivots to a marker** (the VIP door's wall piece, a back door) is not in its plot's frame, so `rbx_zfight.py --with` (full model names, one frame) says nothing about it: `tools/placed_check.py <Plot> <Asset>@<Spot>` moves it to the marker and runs the flicker and held checks on both (issue 2325). Give a wall piece's backs other depths in the wall than the plot's own trim (0.02 against 0.04), or the two meet in one plane at the seam.
- **Trim on a room's walls** (issue 2325): every piece's back goes into the wall at its own depth, corners are cut so two walls' rails never share a volume, a casing stands 0.02 clear of the opening's jambs and head, and a spa plot's trim stays within 0.27 of the wall (`SpaLayout.spec` measures the stands' room from the cap rail). Small round wall art is a flat Cylinder disc, never a squashed ball: twelve of those cost the plot 3,000 triangles. Room pictures: `tools/spa_sheet.py`; shape cost: `tools/shape_count.py`.
- **A plot's SpotWorker markers are the closed-VIP stand spots** (`SpaLayout.STAND_SPOTS`); `SpaLayout.spec` has a test that fails when a model's markers and that table part ways, so move both together.
- **A piece hung "on the fur" just outside a body box hangs on whatever coat piece is there** (issue 2378, the hip bag 0.01 off the flank): patterned coats held it, the three plain coats left it in the air and only `grounded.py` saw it. Sink a worn piece's inner face into the body (0.03 clears the flank patches' inner faces), and run `grounded.py` on every coat that wears it, plain ones included.
- **The scratch disk fills** with worktrees and renders; a removal with a shell variable target is blocked, use literal paths.

## Files here
- `tools/`: one-off sheet, search and check scripts from past issues (sheets: `sheet.py`, `petsheet.py`, `tubsheet.py`; z-fight finders `zf*.py`). The real generators and checks live in the game repo.
- `store-art/`: store picture picks Derek uploads. `group-brand-2026-11-30/`: group icon and banner options.
- `image-gate-audit.md`, `asset-library-reuse.md`: standing references. `step-icons/`, `reference/`, dated issue folders (`cat-ideas-1770/`, `town-map-1768/`, ...): past deliverables.
