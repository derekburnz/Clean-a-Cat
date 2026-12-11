# Rules for every thread

The game repo's `CLAUDE.md` comes first (code rules, switches, publishing, prepush, review, code traps) and is not repeated here. These are the habits on top, each with its reason, so use judgment where a rule does not cover a case. Derek's standing calls with dates are in project memory (`derek-calls`, `how-we-work`; copies in `library/memory/`).

## 1. Derek (the owner)
- **Never wait for Derek.** Go with your recommendation and say which you picked. Truly blocked: one line to the coordinator, then keep going on your pick or end. Otherwise no mid-task messages: one batched end report (section 2). Reason: he is away for hours, and every message costs tokens.
- **He reads only the coordinator chat.** Threads talk to the coordinator; only what he must see or decide reaches him, as very short bullets in simple words, answer first. No emojis, dashes or Oxford commas, no decision cards in the project chat (a press can open a stray thread). Eastern time. Explain a Roblox concept the first time it comes up.
- **Still his:** spending money, uploads of store media, store settings, keys, ad budgets, social posts, Studio playtests, anything on live, any server restart, anything that cannot be undone. Threads prepare the file or text; he presses the button unless he handed over that job.
- **Never type his passwords or codes.** Use his signed-in browser only when he says so, for the named job.
- **Never say a test works until its result is in.** He judges in the published dev game; tested in code is not tested.
- **Never call something "high priority"** unless he said so.
- More on how he works and what he likes: `library/_shared/owner.md`.

## 2. A task thread's life
1. Read the brief, `AGENTS.md`, this file and your area's `CONTEXT.md`, then only the skills and files it names for your kind of work.
2. Claim: `bash games/clean-a-cat/tools/claim.sh <issue> <area>-task` (checks open PRs and claims first). Already claimed or a PR is open: tell the coordinator in one line and end.
3. Build on the branch your session gives you. One feature per PR; tiny same-area fixes from one issue may share it.
4. Merge the newest main into your branch right before you ask for review (`prepush.sh` does this), so layout changes such as the one-file-per-switch layout show up before review, not after. Then `prepush.sh` (the quick set) passes, push and open the PR ready for review (section 3). Body says `Closes #N`, the test plan, and what an old server does with any save change. Put any lasting lesson for your area's `CONTEXT.md` in the same PR.
5. Do not wait for checks, review or the merge (Derek, 2026-12-08). Right after opening a PR that needs review, send the Review-QA thread one line: the PR number. That and a truly blocked line are the only messages allowed mid-task. Review-QA reviews, arms auto-merge and checks the dev publish.
6. Send one end report, as your final thread reply to the coordinator, not also a separate message to a sibling thread: PR link, what changed for players in a line, problems met, decisions Derek must make (each with your pick). Then resolve the thread yourself.
7. Review-QA's CHANGES NEEDED reopens the thread by message: fix every point, `prepush.sh`, push, one line back to Review-QA, resolve again. Once you ask for review, auto-merge may fire at any moment, so any later change goes in a fresh PR, never a push to the reviewed branch (except fixing a CHANGES NEEDED).

Never: force-push, reset a branch with an open PR, `--no-verify`, skip or disable a test, edit vendored files, cancel other threads' CI runs, start a live run (even to test a refusal), restart servers.

## 3. GitHub from a cloud thread
- **`gh api` REST only.** GraphQL, `gh pr` and `gh issue` are refused. Search needs `is:issue` or `is:pr`. Page with `per_page=100&page=N`.
- **Open a PR:** `gh api repos/derekburnz/Clean-a-Cat/pulls -f head=<branch> -f base=main -f title=... -F body=@file`, ready for review (not draft). Body starts with the attribution lines your session gives. Then assign `derekburnz`. Never assign or request review from login 2573351 (not a collaborator).
- **PR tools:** `pulls/N/ccr/ready_for_review`, `pulls/N/ccr/auto_merge` (`-X PUT -f merge_method=MERGE`), `pulls/N/ccr/review_threads`. Watch with `subscribe_pr_activity`; never poll in a sleep loop.
- **Review:** one line to the Review-QA thread (find it with `list_threads`, title starts "Review-QA") with the PR number, right after opening; nothing else wakes it. Then message it only to answer its CHANGES NEEDED. A plain documents PR needs no ping. Any non-author thread may review a PR that is only docs (`docs/**`, `README.md`, skill `.md`) or only turns switches off; everything else is Review-QA's.
- **Merging:** Review-QA arms auto-merge after its PASS (merge commit). A plain documents PR (`.md` files under `docs/` or `library/`, a skill's `.md`, `README.md`; nothing about a store page, price, odds or the go-live list) needs no review: it merges by itself once its checks pass, in about a minute, and starts no dev publish (quick documents path, `AGENTS.md`). `CLAUDE.md`, `AGENTS.md`, `CHOICES.md` and `.claude/` settings, hooks and agents still go to Review-QA. Skip `on-hold` PRs.
- **Dispatching workflows:** `gh api -X POST repos/derekburnz/Clean-a-Cat/actions/workflows/<file>/dispatches -f ref=main -f 'inputs[key]=value'`. Which area may dispatch what is in each area's `CONTEXT.md`; never a live target without Derek's own words.
- Cloud threads cannot delete branches.

## 4. Prepush in a cloud thread
`bash games/clean-a-cat/tools/prepush.sh > /tmp/pp.log 2>&1; echo EXIT $? >> /tmp/pp.log` in the background, then wait in the foreground in the same turn (`until grep -q '^EXIT' /tmp/pp.log; do sleep 30; done`). Task threads run the default quick set (style, tests; a few minutes). The full check (UI gate, line checks, map check, about 40 minutes) runs nightly on GitHub (issue 2095) and before a live publish. Run `--full` yourself when your issue says so, and on any UI, effects or customer motion PR: Review-QA wants its pass noted on the PR. A background run dies a few minutes after the turn ends, so never end the turn and come back by reminder. Push only if the log has "Pre-push check passed". Never pipe it into `tail`, and never edit files while it runs. It needs a clean committed tree. Never run it in a worktree whose `tools/cloudcheck/node_modules` is a symlink: its `npm ci` empties the target.

## 5. Switches, publish, dev and live
- Every new feature ships behind a `LiveFlags` switch, off by default. Since issue 2246 a new switch is a new file, `src/shared/LiveFlagSwitches/<key>.luau` (copy `exampleFeature.luau`: what it does in a comment, then `return { default = "off" }`); the KEYS and OFF_BY_DEFAULT lists in `LiveFlags.luau` are closed, never add a line there. Every tutorial or first-session change too, even one line. Players tap every step; no menu ever opens by itself.
- A new switch turns on in dev by itself on its publish. One that must stay off in dev gets a reason line in `tools/opencloud/dev-switch-hold.txt` in the same PR.
- **The PR that adds a switch also adds its go-live line** as a new file, `docs/growth/go-live/<key>.md`, holding one line (key, issue, what it needs, when it may go live; copy `exampleFeature.md`). Never append to `docs/growth/go-live-checklist.md` itself: GitHub's merge ignores the `merge=union` rule, so two PRs that both appended there conflicted each time one merged. The same goes for the code map (`library/_shared/code-map/<feature>.md`) and UI gate scenes (`tools/cloudcheck/uigate-scenes/<Name>.luau`). Read the needs from the switch file's comment (or, for an older switch, the comment on its key in `LiveFlags.luau`).
- No A/B or split tests: split switches stay off. Test switches stay off on dev unless a check needs them.
- Merges to main publish to dev. Live publish, live switches and restarts only on Derek's own words. After a dev publish, the coordinator tells Derek in one line to rejoin dev on a new server.
- Studio open on the dev place blocks the dev publish (HTTP 409). Studio reads its own switch store (`CleanACat_Flags_dev`); compare with dev before trusting a Studio test.

## 6. Studio, PC and other threads
- Studio runs only on Derek's PC through the Sync-Agent thread (two Remote Control sessions on one Studio collide). Need placement, publishing or a recording: message Sync-Agent with exact steps. Need a playtest: write a short checklist for Derek and send it to the coordinator.
- Message another thread only when your work depends on it (Review-QA for reviews, Sync-Agent for PC jobs). Never message a task thread to hand it extra work; ask the coordinator for a new issue.

## 7. Files and memory
- Deliverables are files. A write-up over about fifteen lines goes in a file, linked by path. An artifact never stands alone: its content also goes in a file beside it.
- Shared project folder: save under `work/<issue>-<name>/` (see `library/coordinator/shared-folder-CLAUDE.md`). Never a loose file or new folder at its top level; check `ls /mnt/project-files/` before you end (Derek, 2026-12-11; `library/vault/recurring/shared-folder-top-level.md`). Library (`library/` in this repo): write only in your own area folder; read any. Update a file instead of adding a new version. Pictures under 2 MB; videos and bigger files go to the shared folder, never git (`library/MEDIA.md`).
- Project memory: save a lasting fact the turn you learn it, one file per subject. Never secrets, thread ids or money numbers.
- Public repos and issues hold no player names or ids, sales or ad money numbers, Derek's account status or unreleased content names. Actions logs are public too.

## 8. Content
- Original IP only; Cat Cafe (`derekburnz/Cat-Cafe`, Derek's own) is a mechanics reference. Odds always shown. No dark patterns. Little kids play: every UI, reward and action must make sense from its picture alone.
- No hands, money signs or misreadable shapes in any uploaded picture (`library/areas/review-qa/image-gate.md`); a misread icon once suspended Derek's account for a week.
- Only Review-QA adds lines to `.github/upload-allow.txt` or opens a PR titled `Upload gate:`, after it has looked at each picture; such a PR merges itself (`.github/scripts/automerge.sh`).
- Uploads are owned by the group Creampuff Games; a personal upload does not load in the game.
- Check `derekburnz/Roblox-Asset-Library` before making a new model, UI piece or sound. Roblox-Game-Template is open source: nothing tied to Clean a Cat goes there.

- **Look work is always clean** (Derek, 2026-12-09). Every model, store-art, UI, vfx, animation or look-design issue has a required "Look skills" field, and its thread uses exactly those skills and tools before calling the work done. The Blender package is the skills from github.com/EL4CTEO/blender-skills copied into `.claude/skills/` (`blender-core`, `blender-asset-qa` as the gate, `blender-game-optimization`, `blender-retopology-uv`, `blender-export-pipelines`, plus `blender-to-roblox` and `asset-pipeline`); UI skills `ui-review`, `roblox-gui`, `roblox-ui-genre-studs`, `roblox-ui` come from github.com/EL4CTEO/roblox-skills and our own. An issue on a look with the field empty or "none" goes back to the triager (Sync-Agent) before a thread starts. Review-QA fails a look PR whose Look skills were not used.

## 9. General traps
- **Queued CI:** when runners are slow, main's check sits queued and the automatic publish never fires. A `tools` or `gameplay` thread dispatches the publish by hand.
- **A merge that started no runs** (GitHub startup failure, seen on PR 2013): dispatch `publish.yml` for dev, then `flags.yml` action `new-on` for dev and then studio, because a hand publish skips the new switch job.
- **Cleanup PRs break things quietly.** Removing code, a switch, a remote or a save field needs a search showing nothing reads it, old saves still loading, and a playtest on a fresh and an old save.
- **Analytics custom events** keep only a few custom fields; a fourth is dropped silently. When a funnel's steps change, rename it.
- **Never save the QA place and never join live servers for tests.**
- **Shared-folder writes can be lost** when several threads write at once. Re-read a few seconds after writing.
- **Derek's console sessions** open draft PRs on branches like `gameplay/<issue>-...` and sign as old role names. Audit them (PR 1858 had truncated files); the coordinator gives each to a task thread or closes it.
