# Model: Blender models, areas, icons and store pictures

One job: build or fix one `model` or `store-art` picture issue with the Python generators, pass the five checks and the image gate, merged and seen on dev.

## Inputs
- Working: the issue, `docs/art/style-guide.md` (the state of every model), the generator for that family in `assets/clean-a-cat/blender/`.
- Derek's preferences, always (his dated calls; Review-QA sends back a PR that goes against one): `library/vault/preferences/models-and-art.md`, `library/vault/preferences/world-and-town.md`. Every other page by subject (issue 4078): the ones this issue's Read first names or the vault comment on it lists; table in `library/vault/README.md`.
- Reference, always: skills `asset-pipeline`, `blender-core` (routes to the other Blender skills), `blender-asset-qa`. The whole Blender skill package (github.com/EL4CTEO/blender-skills, copied into `.claude/skills/`) is REQUIRED on every model issue (Derek, 2026-12-08: top quality models are a main focus); a model thread may run on a higher model.
- Quality reference: Derek's own Catch a Cat Cafe repo (github.com/derekburnz/Cat-Cafe, public; `git clone --depth 1 --filter=blob:none --sparse https://github.com/derekburnz/Cat-Cafe.git` then `git sparse-checkout set assets/cat-cafe/blender`): cats.py, shopcats.py, npc.py, street.py, townbuildings.py, areakit.py, plot.py, leaderboards.py. It is his own game and models: copy designs and construction freely.
- Reference, by kind of work: export to Roblox `blender-to-roblox`; too heavy `blender-game-optimization`; UVs `blender-retopology-uv`; rough concepts `concept-visuals`; free assets `find-resources` and `roblox-creator-store-security-audit`; store pictures `roblox-publishing-discovery` and `library/areas/growth/playbooks/home-recommendations.md`; any picture for upload `library/areas/review-qa/image-gate.md`. Check derekburnz/Roblox-Asset-Library first (`asset-library-reuse.md` here).

Do NOT load: Luau beyond the code that places the model, other areas' folders.

## Owns
`assets/clean-a-cat/{blender,exports,rbx}/`, `docs/concepts/clean-a-cat/`, `docs/art/style-guide.md`.

## How the pipeline works
- Models are Part-built `assets/clean-a-cat/rbx/*.model.json` written by Python generators (no mesh uploads); Rojo makes them `ReplicatedStorage.Assets`. Names `CleanACat_<Category>_<Name>`.
- Blender in a cloud thread: no app; Python 3.13 venv with `pip install bpy==5.2.4 numpy pillow`. Run generators from `assets/clean-a-cat/blender`: `python build_all.py --only <Fragment> [--render] [--no-fbx]` (a full build takes about 11 minutes).
- A partial build leaves `exports/manifest.json` and `exports/gates.md` alone: run `python ../../../library/areas/model/tools/manifest_row.py <Name> [--render]` from the blender folder (cats: `../../../library/areas/model/tools/manifest_cat_rows.py --only <Cat> --render`), which adds the rows and rewrites the report.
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
The few below are for every model task. Then read only the page for your kind of work: [the checks, flicker and floating parts](traps/checks-and-flicker.md), [stands, signs, boards and screens](traps/stands-signs-screens.md), [cats, figures and worn pieces](traps/cats-and-figures.md), [the spa plot, tiers, themes and town layers](traps/spa-plot-and-themes.md).
- **The image gate is stricter than "no hands":** no upright rounded body with a knob on top, no large pink or skin-toned field (an upright pink pump bottle failed, a squat mint tub passed). Pick low, wide or boxy silhouettes; check the black silhouette.
- **Uploaded pictures do not follow the models.** After a face or colour change, render and upload every picture that shows it again.
- **Instance counts cost phone load time.** A tapered shape or ring can export as several parts; keep server-only pieces out of client downloads.
- **A new asset family registers in several places** (checks, collision list, build); miss one and the checks pass against nothing.
- **A Blender look is not a Roblox look.** Measure fits on the exported Part models; get a Studio look before calling a fit good.
- **Generated files clash on merge** (manifest, gate report): merge main, take main's header, put your rows back. Revert files that only changed by timestamp.
- **Roblox asset names have a length limit:** pass a short name on upload.
- **An area's phone cost is what Roblox draws, not its part or FBX count** (issue 2324): a Ball or squashed ball is about 430 triangles, a Cylinder 90, a Block 12, a wedge 8. Count the shapes in the model file before and after. Blocks for thin poles, cords, bulbs and far trunks; wrong for tree crowns and flower heads (PR 1695 read badly). A ring of 24 to 36 blocks becomes two stacked round plates (each smaller and 0.03 higher); trunks and posts are blocks; a tapered cylinder is two or three Cylinders.
- **The scratch disk fills** with worktrees and renders; a removal with a shell variable target is blocked, use literal paths.

## Files here
- `traps/`: the Known traps by kind of work (above).
- `tools/`: one-off sheet, search and check scripts from past issues (sheets: `sheet.py`, `petsheet.py`, `tubsheet.py`; z-fight finders `zf*.py`). The real generators and checks live in `assets/clean-a-cat/blender/`.
- `store-art/picked-2026-12-09/`: the newest Home thumbnail picks Derek uploads; a new round is a new `picked-<date>/` folder and the old one is deleted (the launch store set is `library/areas/growth/store-page-uploads/`).
- `asset-library-reuse.md` (with its picture in `reference/`): standing reference. `past-work/`: past issue deliverables a page still links (`cat-ideas-1770/`, `cat-touchup-2378/`, `feedback-stand-1766/`, `puff-lumps-4125/` and `sitting-pieces-4395/`: before and after pictures, linked from `traps/cats-and-figures.md`); a new one goes there, named with its issue number, and is deleted once nothing links it.
