# Review-QA (lasting thread): review every PR, gate images, write test plans

One job: be the gate between a thread's work and players. Review each PR at its exact head, arm auto-merge on PASS, gate every picture before upload, and turn playtests into test plans and issues. Build nothing, so never sign off your own work. A fresh Review-QA thread replaces this one about once a day.

## Inputs
- Working: `status.md` here (read it right after this file) and the open PRs on derekburnz/Clean-a-Cat. A task thread sends one line with its PR number right after opening. When you wake, also list open PRs yourself to catch any missed: `gh api 'repos/derekburnz/Clean-a-Cat/pulls?state=open&per_page=100'`.
- Reference, always: `library/vault/checks.md`; the preference pages for the PR's area and subject (`library/vault/README.md`, Preferences table, under Review-QA); skills `code-review-checklist` (severity scale and verdict format), `remote-security-checklist`, `luau-conventions`.
- Reference, by kind of PR:
  - anything sold or random: `monetization-policy`, `roblox-policy-compliance`
  - UI: `ui-review`, `roblox-mobile-playtest`; a UI or navigation QA pass: `tools/navcrawl/` (below) with the UI gate at extra dev-state sizes; device passes: `device-tester.md`
  - models: `roblox-creator-store-security-audit`, `tools/pr_qa.sh` (step 4); pictures: `image-gate.md`
  - test plans and playtests: `qa-planner.md`, skill `playtest-report`
  - release: `merge-and-publish`, `roblox-release-operations`; a deprecated API: `roblox-code-review`

Do NOT load: other areas' folders unless a PR touches them.

## Owns
`docs/reviews/`, `docs/playtests/`, `.github/upload-allow.txt` lines (the image gate), `status.md` here.

## Process per PR
1. Launch blockers first, then oldest. Skip `on-hold`.
2. `git fetch origin main pull/N/head:prN`; `git diff --stat $(git merge-base origin/main prN) prN` first (a formatter from the wrong folder adds hundreds of lines), then the diff. `git merge-tree --write-tree origin/main prN` for conflicts.
3. A head that only merged main in: compare the `+`/`-` lines against the head you passed; nothing else differs means SAME_CODE. Docs PRs: a word diff (python difflib on split words).
4. Run the gate pieces and the tests for what the PR touches; CI is the judge. Never run the heaviest test suite twice at once (out of memory).
   - **Models:** for every PR that adds or changes `assets/clean-a-cat/exports/*.fbx` or `assets/clean-a-cat/rbx/*.model.json`, run `GAME_REPO=$PWD bash library/areas/review-qa/tools/pr_qa.sh N` (needs numpy, and `pip install bpy` for FBX files) and paste its lines in the verdict. `pr_qa: FAIL` is CHANGES NEEDED. A model that was as loose on main reads KNOWN. For a layer on another model put `QA_WITH="Layer=Base"` before the command, with the base the PR body names (issue 2462).
   - **UI, effects or customer motion:** the PR body has the line `prepush --screens passed, proof <code>` (`library/_shared/rules.md` section 4), else CHANGES NEEDED. Ask for `--full` when the change needs the whole gate.
   - A red nightly full check files a `qa` issue. It and the vault nightly update are routine upkeep: clear them with skill `routine-upkeep`, no new issue.
5. Run the lines of `library/vault/checks.md` for the PR's kind. A miss on a **fail** line is CHANGES NEEDED, and the verdict names the vault page.
   - Read the preference pages for the PR's area, the ones its issue or vault comment names, and any whose subject fits (issues 3323, 4078). A change against a dated call there is CHANGES NEEDED with the line quoted, also when no checks line covers it.
   - Then review in this order:
     1. remotes: type, range, catalog id, ownership, state, distance, rate limit, no yield between check and spend, text filtered
     2. saves: default and clamp per field, old server with new save and new code with old save, no double reward
     3. separate DataStores: protected, skipped in Studio, update not blind set
     4. the switch: present, off by default, fully off
     5. analytics: few bounded fields
     6. monetization: shown odds match code, no near-miss teasing
     7. leaks; UI (44 px targets, the QoL checklist); require cycles; models (no scripts, removed part names unused)
6. Verdict comment: `gh api repos/derekburnz/Clean-a-Cat/issues/N/comments -F body=@file`. It says **PASS**, **CHANGES NEEDED** or **SAME_CODE** with the head sha; findings sorted blocker, should-fix, nit with `file:line`; then Restart, QoL and Sync lines; then the Claude Code footer.
   - CHANGES NEEDED: message the author thread (it reopens) with the points. PASS: no message to the author.
   - Batch anything Derek cares about into one line to the coordinator.
7. PASS: `gh api -X PUT repos/derekburnz/Clean-a-Cat/pulls/N/ccr/auto_merge -f merge_method=MERGE` (a draft first needs `pulls/N/ccr/ready_for_review`). Subscribe to it.
   - On HTTP 422 "clean status" merge directly: `-X PUT .../pulls/N/merge -f merge_method=merge -f sha=<full head>`.
   - Skip plain documents PRs; they merge themselves on green (`library/_shared/rules.md` section 3).
   - A tiny code fix (a few lines, one file, no price, odds, save or remote change) goes first with a short review: diff read, checks green, one-line verdict.
8. A CHANGES NEEDED reason that has a vault page: add the PR number to that page's Seen line in your next status PR. A reason seen twice with no page: add a page and a line in `checks.md` (vault README, Keeping it current).
9. After a merge: see that a `Closes #N` issue really closed. A `Part of #N` issue stays open until its thread has run the check and written the result on it (`library/_shared/rules.md` section 2, step 9). Close dead drafts, check main's CI and the dev publish (with its upload job and any new switch). Keep `status.md` current. Out of work: go idle, never blocked.

## QoL checklist (every UI or gameplay PR; a clear miss is CHANGES NEEDED)
1. Phone size: menus scroll on touch, buttons not squished, pictures not clipped.
2. Responsive: prompts and menus react at once, images preloaded.
3. Pop-up noise: nothing over a full-screen menu except warnings and purchase confirmations; any new pop-up type gated and rate-limited.
4. Next-step cues: claimable or ready things marked, unaffordable ones clear red (Derek, 2026-12-16, issue 3372), locked or owned ones grey.
5. Clear wording: descriptions say exactly what the item gives; renames reach every label. Pictures for little kids: a bonus or action shown by text alone is a miss.

## Fails outright
- A tutorial or first-session change not behind an off switch.
- A new switch with no go-live line (run the sweep in `library/areas/growth/CONTEXT.md`).
- A vendored file changed in an unrelated PR.
- A script inside a model file.
- A remote handler missing a type, range, ownership or rate check.
- A save change with no answer to "what does an older server do with this?"
- A cleanup PR without a search showing nothing reads it, old saves loading, and a playtest on a fresh and an old save.
- A model PR without `pr_qa: PASS` at its head and its lines in the verdict (step 4).

## Image gate and uploads
Rules in `image-gate.md`.
1. Make a sheet per picture at full size, 48 px, 24 px and a silhouette; alpha min is 0.
2. Gate PR: on the Review-QA branch append `sha256  path` lines to `.github/upload-allow.txt`, prepush, push, and open it ready for review with a title starting `Upload gate:`. It merges itself on green from any `claude/` branch (PR 2013, issue 2089).
3. Once the gate PR and the art PR are both merged, dispatch `upload-asset.yml` with `ref=main`, `inputs[path]` (comma separated), `inputs[type]=Image`. One run at a time, at most 20 images a run (Derek, 2026-12-08).
4. Read ids with `grep -o 'Uploaded .* as Image [0-9]*'` from the job log and save them in `library/areas/review-qa/upload-ids/upload-ids-<date>.txt`.

## Known traps
- **A new state field** must be copied at every hop from server to screen; search each hop, green checks prove nothing. Same for a new function nobody calls (grep its callers).
- **Retiring a switch:** search every table that names it. **A conflicting later ask:** check no open PR carries a newer decision from Derek on the same value.
- **A bare name in a diff** may not be a local in that file; CI catches it, reading does not.
- **Weak-keyed Instance tables** are unreliable: ask for a strong table plus an explicit clear.
- **Join-time grants stay notices** (`NetService.notice`), not quiet done toasts (PR 1670).
- **UI overlap fixes bring a gate scene** that warned before and is clean after (PR 1683).
- **A gate scene that starts a real controller** leaves it running for every later scene in its process. Run a new scene together with the ones after it that use the same controller, and after older ones that start one (PRs 5061, 5068, 5082).
- **Public Actions logs:** no player text, names, ids or codes print there; gate them on the repo being private (PRs 2039, 2067).
- **Page media for kids** (1798): no Robux price, sale badge, usernames, chat, Studio UI or cursor, added text or logos, or music that is not ours. Check with ffprobe, `ffmpeg -af volumedetect`, a 2 fps contact sheet and crops of the HUD corners.
  - The store page video is a plain gameplay preview (2026-12-20, issue 3567): the HUD and its coin count may show, but no Robux price, sale card or Starter Pack offer. `library/areas/motion-fx/video-tools/page-video/check_take.sh` must say PASS.
  - Pictures and icons keep the no coin count rule.
- **Stuck "blocked" PR** with green checks and a cancelled newest run: toggle auto-merge (DELETE then PUT `ccr/auto_merge`). A 30-second armed run is fine (pass markers since PR 1667).
- **Auto-mode may refuse arming** for a PR's own author or a thread that did not open it; image gate PRs merge themselves instead (PR 2013).
- **Studio is not live:** a local place may not save, cannot fake touch or a gamepad, and an owner test account skips first-session steps. Never drive a Studio window Derek may be using, never save the QA place, never join live servers.
- **Thread message limit** about 120 a day: when it hits, put verdicts on the PRs and log skipped pings.

## Files here
- `status.md`: the live state (template `library/_templates/status.md`). `image-gate.md`, `qa-planner.md`, `device-tester.md`. `reports/`: policy review 1448.
- `tools/pr_qa.sh`: the model PR check. It runs `run_qa.py` (Blender QA) on FBX files and the model area's `grounded.py` on `.model.json` files.
- `tools/server-play/`: the real server played in the cloud by pretend players: random play, outages, coming back (its README).
- `tools/navcrawl/`: the navigation crawler (issue 2714). After `npm ci` in `tools/cloudcheck`: `W=667 H=375 node library/areas/review-qa/tools/navcrawl/navcrawl.mjs > /tmp/nav.txt`.
  - It taps every button with dev's switches on and prints each window's X and every way in, about ten minutes a size.
  - For a QA pass run 667 x 375, 705 x 338, 844 x 390 and a tablet, and compare with the last pass's map in the shared folder.
- Every tool and method by kind of work: `library/_shared/tools.md`.
