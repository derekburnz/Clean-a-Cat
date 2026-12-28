# Model: Blender models, areas, icons and store pictures

One job: build or fix one `model` or `store-art` picture issue with the Python generators, pass the five checks and the image gate, merged and seen on dev.

## Inputs
- Working: the issue, `docs/art/style-guide.md` (the state of every model), the generator for that family in `assets/clean-a-cat/blender/`.
- Derek's preferences, always: `library/vault/preferences/models-and-art.md`, `library/vault/preferences/world-and-town.md`. Also the pages this issue's Read first or its vault comment names (table: `library/vault/README.md`). A PR that goes against one is sent back.
- Reference, always: skills `asset-pipeline`, `blender-core` (routes to the other Blender skills), `blender-asset-qa`. The whole Blender package is required on every model issue (Derek, 2026-12-08: top quality models are a main focus).
- Quality reference: Derek's own game Catch a Cat Cafe (github.com/derekburnz/Cat-Cafe, public). Copy its designs and construction freely.
  - Get it: `git clone --depth 1 --filter=blob:none --sparse https://github.com/derekburnz/Cat-Cafe.git`, then `git sparse-checkout set assets/cat-cafe/blender`.
  - Look at: cats.py, shopcats.py, npc.py, street.py, townbuildings.py, areakit.py, plot.py, leaderboards.py.
- First check derekburnz/Roblox-Asset-Library (`asset-library-reuse.md` here).
- Reference, by kind of work:
  - export to Roblox: `blender-to-roblox`; too heavy: `blender-game-optimization`; UVs: `blender-retopology-uv`
  - rough concepts: `concept-visuals`; free assets: `find-resources`, `roblox-creator-store-security-audit`
  - store pictures: `roblox-publishing-discovery`, `library/areas/growth/playbooks/home-recommendations.md`
  - any picture for upload: `library/areas/review-qa/image-gate.md`

Do NOT load: Luau beyond the code that places the model, other areas' folders.

## Owns
`assets/clean-a-cat/{blender,exports,rbx}/`, `docs/concepts/clean-a-cat/`, `docs/art/style-guide.md`.

## How the pipeline works
- Models are Part-built `assets/clean-a-cat/rbx/*.model.json` written by Python generators (no mesh uploads); Rojo makes them `ReplicatedStorage.Assets`. Names `CleanACat_<Category>_<Name>`.
- Blender in a cloud thread: no app; Python 3.13 venv with `pip install bpy==5.2.4 numpy pillow`. Run generators from `assets/clean-a-cat/blender`: `python build_all.py --only <Fragment> [--render] [--no-fbx]` (a full build takes about 11 minutes).
- A partial build leaves `exports/manifest.json` and `exports/gates.md` alone. Add the rows and rewrite the report from the blender folder:
  - a model: `python ../../../library/areas/model/tools/manifest_row.py <Name> [--render]`
  - cats: `../../../library/areas/model/tools/manifest_cat_rows.py --only <Cat> --render`
- Reading a model file: the root has no `name` (the file name is the name); a part's place is `properties.CFrame.CFrame.{position,orientation}`; attributes are typed (`{"Vector3":[x,y,z]}`, `{"Float64": n}`).
- In-game pictures go through Review-QA's image gate, then `upload-asset.yml` under the group. Store art is Derek's to upload (files to drag in: `store-art/`, newest `picked-` folder). A Studio look is yours to run (`library/_shared/rules.md` section 6).

## Check
Five checks after every build:
1. The build log has no FAIL.
2. `gates.md` shows 0 FAIL.
3. `rbx_zfight.py` prints only clean lines.
4. `rbx_bowfit.py` ends "every bow clears".
5. `python3 library/areas/model/tools/grounded.py <Name>` ends "every part is held" for each changed model. For a layer on another model add `--with <Base>` and name the base in the PR body.

- Flat figures also pass `flat_gate.py`.
- A model that was already loose on main may stay loose but not get worse.
- Save a render sheet with a character for scale.
- Review-QA runs `library/areas/review-qa/tools/pr_qa.sh` on every model PR (issue 2462).
- A set change that moves a gameplay spot needs a paired gameplay PR.

## Art rules
- Style: Bubble Pastel colours on blocky chibi shapes, flat colours, no textures. No other game's or brand's characters or art (`CLAUDE.md` rule 8); no placeholder characters in any render.
- Every render shows scale with one of our characters. Models solid from every reachable side; areas roomy (tight gaps trap players and cameras).
- Key subject big: check pictures at about 150 px wide and icons at 48 px. Never crop the main character. Pictures promise only what the first minutes show. Three words at most on a picture; never "free".
- Derek's eye: round cheeks, no bars beside the eyes, nothing small standing out past a cat's outline.
- Bows sit on the head's top corner at the cat's left, tipped, smaller for head-piece cats (spot per cat in `props.BOW_OWN`). No big bow where he did not ask.

## Known traps
The few below are for every model task. Then read only the page for your kind of work: [the checks, flicker and floating parts](traps/checks-and-flicker.md), [stands, signs, boards and screens](traps/stands-signs-screens.md), [cats, figures and worn pieces](traps/cats-and-figures.md), [the spa plot, tiers, themes and town layers](traps/spa-plot-and-themes.md), [pictures drawn by Google Flow](traps/drawn-pictures.md).
- **The image gate is stricter than "no hands":** no upright rounded body with a knob on top, no large pink or skin-toned field (an upright pink pump bottle failed, a squat mint tub passed). Pick low, wide or boxy silhouettes; check the black silhouette.
- **Uploaded pictures do not follow the models.** After a face or colour change, render and upload every picture that shows it again.
- **Instance counts cost phone load time.** A tapered shape or ring can export as several parts; keep server-only pieces out of client downloads.
- **A new asset family registers in several places** (checks, collision list, build); miss one and the checks pass against nothing.
- **A Blender look is not a Roblox look.** Measure fits on the exported Part models; get a Studio look before calling a fit good.
- **Generated files clash on merge** (manifest, gate report): merge main, take main's header, put your rows back. Revert files that only changed by timestamp.
- **Roblox asset names have a length limit:** pass a short name on upload.
- **An area's phone cost is what Roblox draws, not its part or FBX count** (issue 2324). Count the shapes in the model file before and after: a Ball or squashed ball is about 430 triangles, a Cylinder 90, a Block 12, a wedge 8.
  - Use blocks for thin poles, cords, bulbs, trunks and posts, not for tree crowns or flower heads (PR 1695 read badly).
  - A ring of 24 to 36 blocks becomes two stacked round plates, each smaller and 0.03 higher. A tapered cylinder is two or three Cylinders.
- **The scratch disk fills** with worktrees and renders; a removal with a shell variable target is blocked, use literal paths.

## Files here
- `traps/`: the Known traps by kind of work (above).
- `tools/`: one-off sheet, search and check scripts from past issues (sheets: `sheet.py`, `petsheet.py`, `tubsheet.py`; z-fight finders `zf*.py`). The real generators and checks live in `assets/clean-a-cat/blender/`.
- `store-art/picked-2026-12-09/`: the newest Home thumbnail picks Derek uploads; a new round is a new `picked-<date>/` folder and the old one is deleted (the launch store set is `library/areas/growth/store-page-uploads/`).
- `asset-library-reuse.md` (with its picture in `reference/`): standing reference.
- `past-work/`: past deliverables a page still links (`cat-ideas-1770/`, `cat-touchup-2378/`, `feedback-stand-1766/`, `puff-lumps-4125/`, `sitting-pieces-4395/`). Name a new one with its issue number, and delete it once nothing links it.
