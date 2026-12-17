---
name: review-qa-traps
description: Review-QA's fast PR check method and traps (2026-12-16 queue): gate, image gate, CI blind spots
---
- Fast PR check (cloud): merge the PR onto origin/main in a detached worktree, then run the PR's own scenes plus neighbours at all 18 gated sizes in groups of 3 (`node uigate.mjs --gated --list | xargs -n3`, then `--sizes a,b,c --scene A,B`). About 5 to 10 min for 30 scenes. An empty scene list runs the WHOLE gate and times out: check it first.
- CI green is not enough: PR 3378's GiveUpSure scene errored at every size locally (shim signals have no `:Fire()`; press with `h.UIShim.fire(h.UIShim.eventOf(b, "Activated"))`) while its PR checks showed UI gate success. Always run the PR's scenes yourself.
- Scene names made by a `scene("Name", ...)` helper do not show in a plain name scan; grep the file.
- A gate scene that turns a switch on must turn it back off in close (petsQuick fix, PR 3383, windowFit and edgeRoom).
- Cache review trap (PR 3383): a tile found by `FindFirstChild("Pet{index}")` right after drawing can be an older kept tile with the same name. Ask for the draw function to return what it made.
- Model PRs: `QA_WITH="Layer=Base" GAME_REPO=$PWD bash library/areas/review-qa/tools/pr_qa.sh N` on origin/main; KNOWN means main had the same loose count. bpy is installed in the cloud now.
- Image gate (PR 3454 then gate PR 3455): check each picture full size, 48 px, 24 px and silhouette; then a branch adding only the sha256 lines to .github/upload-allow.txt, titled "Upload gate: ...", merges by itself. After upload, match every wired id against the upload run logs (PR 3456).
- GitHub can say "dirty" from criss-cross merge bases when a local merge is clean; the author merges main.
- Nightly-only gate fail (passes alone): bisect the run order. Scene order = order of `<size>-X.svg` names in a full run's index.html; script halves `--scene A..,Failing` in parallel (issue 3459, ~30 min at ipadpro). Core scene IndexTabsVariants leaves moreCats, catVariants and 30 cats on: any scene opening the Index turns indexScroll on and back in close (PR 3468).
- A 405 "required status check expected" on merge: arm auto-merge instead (`pulls/N/ccr/auto_merge -X PUT -f merge_method=MERGE`).
