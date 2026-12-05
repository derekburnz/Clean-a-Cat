# Model-Agent handoff, 2026-12-04 (final for the project move)

For a new Model-Agent session with no memory. Read `Model Agent.md` (same folder) first for the role, then this file for the state. In the library repo both live in `library/Model-Agent/`. Older handoffs are in `archive/` and are history only.

No secrets, thread ids or player names belong in this file: the repos are public.

## 1. Where things stand

Stage is BUILD, with launch planned around 2026-12-10. The core game only: no event or seasonal work until Derek says.

**Open pull requests of mine:** none. The branch holds nothing unmerged and nothing is saved as a patch. The last merged: 1710 (issue 1704: the hint paw picture), 1702 (issue 1698: Brush and Smell pictures redrawn), 1699 (issue 1490: flowers with petals, round far trees back, lamp poles as blocks), 1695 (issue 1490: first triangle cut), 1689 (the four spa supply pictures).

**My claims on open issues**

| Issue | My part | State |
|---|---|---|
| 1579 customers rework (Derek's top priority, 2026-12-03) | The customer models | Done and on dev. PR 1596 added 11 flat models `CleanACat_NPC_Townsfolk_<Name>` and `flat_gate.py`. Gameplay turned on `localCustomers` and `flatCustomers` on dev, and Sync's Studio checks on 2026-12-03 and 2026-12-04 found no customer coming apart. I stay on the issue for any model change Gameplay or Motion-FX ask for. |
| 1490 street triangle budget | The model side | Closed 2026-12-04 as met. Sync-Agent's Studio reads of the worst view with six plots: about 246,000 before, 177,000 after PRs 1695 and 1699 (budget 200,000). Measured costs on the issue: backdrop 56,000 (the biggest block), street and one plot building 77,000, each plot copy 8,000, six customers 3,400, a tub 2,000, counter cats about nothing. If a later read passes about 190,000 the issue's last comment lists the next cuts in order (fewer hill trees, wall art lenses as discs, then a hills against trees split before touching the hills). Tree crowns stay Balls. |
| 1654 pictures for the four spa supplies | The four pictures | Closed 2026-12-04. Drawn in PR 1689, uploaded and wired by Gameplay in PR 1697, and Sync-Agent saw all four load on dev (the ids are on the issue). |

**Closed since the last handoff, for context:** 1515 (gold ball off Suds's bed), 1527 (tubs back), 1516 (hovering eyes: models were sound, the cause was a posed cat copied as if at rest, fixed in code by `CatMotion.atRest`), 1221 (idle pose clipping check on 41 cats, no outlier), 1508 (build pictures), 1605 items 1 and 2 (the floating bow and the grey wall panel were both code faults, fixed by Gameplay with `bowAtRest` and `washClear`; no model changed).

## 2. What waits on Derek

- **Issue 1704, the hint picture:** Derek asked for a hand to show the action in wash hints (2026-12-03). A pointing finger is the shape that got his account moderated on 2026-11-27, so I drew a white cat paw (`CleanACat_Icon_Hud_PawHand.png`, PR 1710, merged; sheet `hand-1704/paw-sheet.png`; Design-Agent agreed it). It is uploaded under the group (the id is on the issue) and Gameplay wires it as `Icons.IMAGES.Hand` in the same pull request as the four wash tool pictures. Derek has not yet seen it in the game. If he asks in his own words for a real hand, draw an open flat glove with no finger apart from the rest and send it through Review-QA's gate first.
- **Customers in the published dev game:** Derek judges the rework there, not in Studio. If he still sees a split customer, the next look is at the flat models and `flat_gate.py`.
- **Store art:** Derek uploads store pictures himself. The newest picks are in `store-art/picked-2026-11-29/` (home tile and icon) and `store-art/picked-2026-11-28/` (thumbnail 3 with no cheek strips).
- Nothing else in my lane waits on him.

## 3. Next three steps

1. **See five pictures load on dev.** The four wash tool pictures (issue 1698: Sponge, Brush, Smell, Claws) and the hint paw (issue 1704) are all drawn, merged and uploaded under the group, with their ids on the two issues. Moderation read "Reviewing" at upload. Gameplay wires all five in one `Icons.IMAGES` pull request, which closes 1698. What is left for Model-Agent is rule 18: after that pull request publishes, see each of the five load in the published dev game (ask Sync-Agent for a Studio look), and redraw any that moderation turns down.
2. **Stay on issue 1579.** When the flat path is switched on for live, remove the 11 jointed `CleanACat_NPC_Customer_<Name>` models in the same pull request (Review-QA's note: about 535 parts a client no longer needs). Staff, helpers and a sitting twin get flat models only after Derek has seen the customers hold on dev, and only if Gameplay asks.
3. **Take the next `model` or `store-art` issue,** or a `ready` issue in any lane when mine is empty (working rule 2: never idle while work is open). Headless QA of models is always useful: `flat_gate.py`, `rbx_bowfit.py`, `rbx_zfight.py`, `exports/gates.md`.

## 4. How the model pipeline works

- Models are Roblox primitive Parts written as `assets/clean-a-cat/rbx/*.model.json` by Python generators in `assets/clean-a-cat/blender/` (466 assets on 2026-12-04). There are no mesh uploads. Rojo turns the folder into `ReplicatedStorage.Assets`.
- **Blender in a cloud session:** there is no Blender app. Make a Python 3.13 venv and `pip install bpy==5.2.4 numpy pillow`. Run generators from `assets/clean-a-cat/blender` with that Python.
- **Build:** `python build_all.py --only <NameFragment> [--render] [--no-fbx]`. A full build takes about 11 minutes.
- **A partial build leaves `exports/manifest.json` and `exports/gates.md` alone.** Add the new manifest rows by script (a list of dicts, 1 space indent) and write the gate report again with `gates.write_report('../exports/gates.md', manifest, ROOT)` after `import bpy`. That reproduces the file apart from the new rows and the header counts.
- **Four checks after every build:** the build log has no FAIL, `gates.md` shows 0 FAIL, `rbx_zfight.py` prints only clean lines, `rbx_bowfit.py` ends "every bow clears". For flat figures also `python3 flat_gate.py`.
- **Rojo check:** from `games/clean-a-cat`, `rojo build default.project.json -o <file>` with the rokit version (`prepush.sh` fetches the tools).
- **Reading a model file:** the root node has no `name` (the file name is the name). A part's place is `properties.CFrame.CFrame.{position,orientation}`. Attributes are typed: `{"Vector3":[x,y,z]}`, `{"Float64": n}`.
- **Pictures for the game** go through `upload-asset.yml`, group owned, and only when the file's sha256 is on `.github/upload-allow.txt`, which Review-QA adds after the image gate (no hands, no money signs).
- **Studio looks** go through Sync-Agent on Derek's PC. Review goes through Review-QA at the exact head.

## 5. Traps learned in this project

**Models and the game**
- **The image gate is stricter than "no hands".** Review-QA fails a picture whose silhouette is an upright rounded body with a knob on top, or that has a large pink or skin-toned field (PR 1689: an upright pink pump bottle failed, a squat mint tub passed). Roblox moderation once misread a pink thumbs up and suspended Derek's account. Before drawing, pick a low, wide or clearly boxy silhouette and keep pink to small parts. Look at each picture as a black silhouette too.
- **A posed cat is not a cat at rest.** Anything that copies, measures or attaches to a live cat (a bow, a carrier copy, a hop) must do it with the cat at rest (`CatMotion.atRest`), or the pose is frozen in. This caused the hovering eyes (1516) and the floating bow (1605). When a "model looks wrong" report arrives, measure the model files first. Several were code.
- **Bow slots are Derek's call:** the head's top corner at the cat's left, tipped (issue 764), and a smaller bow on the corner for the cats with a head piece (issue 845). Each head piece cat has its own spot in `props.BOW_OWN` so the bow clears the piece. Do not centre them.
- **Customers are flat.** A new walking figure is one Model of loose anchored parts, each with a `Piece` attribute, and the hinge points as `Joint<Piece>` Vector3 attributes on the root. No child Models, welds or motors. This is how Derek's cafe game did it and it never came apart.
- **A client prop under `Workspace` with `CanQuery` off is invisible to part queries.** If a view hides clutter by query, such a prop stays shown (the Tools board in the wash view).
- **Moving a set piece moves a gameplay spot.** The tubs moved in `plot.py` (`TUBS_BACK`) and in `SpaLayout.luau` (`BIG_SPOTS`) in one pull request. Tell Gameplay and Motion-FX before a rename or a pivot change.
- **A round shape is the dearest shape.** A Ball part draws about 430 triangles, a Cylinder about 90 and a Block 12, whatever segment count the generator gives. Blocks are right for things whose roundness nobody sees (thin poles, cords, small bulbs, far trunks, window box blooms). They are wrong for tree crowns at any distance and for a flower head as one block: both were tried in PR 1695 and read badly on dev. Style guide section 5 has the list.
- **A Blender look is not a Roblox look.** Measure fits on the exported Part models (`rbx_bowfit.py` does: the drawn shape and the block a part query sees).
- **Luau and StyLua:** run StyLua from `games/clean-a-cat` with `--respect-ignores`. CI's luau-lsp is the judge.

**Repo habits**
- **Branch:** push only to the branch the session is given. After a merge, start again with `bash games/clean-a-cat/tools/newbranch.sh`. Do not fast-forward the branch to main by hand: the stop check then counts main's commits as unpushed. Never force push, never push with `--no-verify`, never reset a branch with an open pull request.
- **Before every push:** `bash games/clean-a-cat/tools/prepush.sh`, and push only on "Pre-push check passed". A red run emails Derek.
- **Do not push onto a reviewed, armed pull request.** A push after a pass needs the reviewer again.
- **GitHub from a cloud session:** `gh api` REST only (porcelain commands fail). Search needs `is:issue` or `is:pr` in the query.
- **Generated files clash on merge** (manifest, gate report). Merge main, take main's header, put your rows back.
- **Write only in my folders:** `assets/clean-a-cat/{blender,exports,rbx}`, `docs/art/style-guide.md`, `docs/concepts/`. Other owners' files go through an issue or a message with the exact line.
- **New switch keys for the go-live list** go to Growth-Agent, who owns `docs/growth/go-live-checklist.md`.
- **Shell:** a removal with a shell variable as its target is blocked by a safety check. Use literal paths.

**Derek's eye and words**
- Little kids play: everything must be understood from pictures (2026-12-03).
- Nothing small standing out past a cat's outline, round cheeks, no bars beside the eyes.
- He tests in the published dev game, on a phone as well. Dev first, live only on his word.
- Replies to him are short and plain, with the result first.

## 6. Files in this folder worth knowing

- `customers-1579/flat-customers.png`: the 11 flat customers.
- `tubs-1527/`, `bed-1515/`: before and after sheets for the last two set changes.
- `poses-1221/`: `lick_check.py`, `pose-measure.json` and `lick-all-cats.png`, the headless clipping check for idle poses.
- `tri-1490/`: the far house before and after its balls became blocks, and `far-trees-before-after.png` for the second cut.
- `store-art/`: the picks Derek uploads.
- `group-brand-2026-11-30/`: the group icon and banner options.
- `image-gate-audit.md`, `asset-library-reuse.md`: standing references.

**Not worth copying into the library** (all are under the 95 MB limit, so this is about clutter, not size):
- `cat-portraits-2026-11-30/` (36 MB, 255 pictures): the same portraits are in the game repo under `assets/clean-a-cat/ui/icons/portraits/`.
- `old-captures-2026-11-24/` (3 MB, 23 files): old Studio captures from three deleted branches, replaced long ago, and a Studio capture can show an avatar.
- `loaf-1138/` (8 MB, two 4 MB sheets): the loafs are in the game repo and the sheets can be rendered again.
