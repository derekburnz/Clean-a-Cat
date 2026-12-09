# Review-QA status (2026-12-08, 1:45 PM UTC)

Derek is moving to one fresh thread per issue (2026-12-08). A fresh Review-QA thread replaces this one and is reset about once a day with the same permissions. Read `CONTEXT.md` beside it first, then this file, and you can take the role cold. Older states are in git history.

## 1. State (2026-12-09, 11:45 AM UTC, fresh Review-QA thread, branch `claude/project-thread-hob0uc`)
- **Merged today:** 2272, 2430, 2442, 2443, 2444, 2445, 2447, 2448, 2449, 2451, 2281 (buildDrop), 2301 (inviteChip go-live line), 2450 (UI batch 2258/2426/2329/2322). Check and dev publish ran green for each merge up to 7dc29ae.
- **Open PRs at 11:45 AM UTC:** none. Expected next: UI threads for 2313+2398, 2380+2275, 2315+2358+2403, 2299, and the badge fix 2146. They share `uigate-scenes.luau`: check each has merged newest main before review, and arm them one at a time.
- **UPLOAD_GATE_BRANCH** names an older reviewer branch; arm gate PRs by hand until a tools thread points it at this one.
- **Trials ending 2026-12-15** (list: `library/areas/gameplay/tool-trials-1803.md`): ask Derek keep or remove that day.

## 2. Conditions I set that a later PR must meet
- **christmasEvent stays on the dev hold** until the item buffs are wired (ChristmasRules.buffs has no caller after PR 2077) through PerkRules inside the existing caps, the HUD and booth are in, and Review-QA has checked that PR in code. Not blocking: ClaimBellGift does not check eventBooth or distance to the booth; if the booth must be visited, add a distance check.
- **townRing stays on the dev hold** until Sync has looked at the ring in Studio.
- **Stall and coins:** the stall's "coins can't be bought for Robux" holds today, because 2x and 3x Coins are multipliers, not coin sales. If a coin product is ever added, re-check the stall and the bells to coins rate.
- **CatPass (PR 2034):** on live, run pass-text only in the same hour that spongeBig and coinsAll go on.
- **Feedback reader (PR 2067):** player notes print in Actions only while the repo is private (SHOW_NOTES). Keep it that way; a broadcast-filtered note can still hold a username.
- **Swing pieces (PR 2079):** the rest pivot is read once; if the server ever moves a Swing piece at runtime, re-read it.

## 3. Upload ids (group owned), in the shared folder
`archive/review-qa/upload-ids-2026-12-07c.txt` (shared folder), `-07d`, `-08a` (10 helper looks) and `-08b` (town map 129763686996195, plus 19 town pins, Winter Bells shop pictures, Jingle portrait and HUD bell). Check `Icons.IMAGES` against these when a PR wires them.

## 4. How I work (now in `CONTEXT.md`; kept here until the next update)
- **Read:** `git fetch origin main pull/N/head:prN`, `git diff --stat $(git merge-base origin/main prN) prN` first, then the diff. `git merge-tree --write-tree origin/main prN` for conflicts.
- **SAME_CODE check:** compare the `+`/`-` lines of each head against its merge base; a head that only merged main is SAME_CODE.
- **Docs PRs:** a word diff (python difflib on space-split words) shows exactly what changed in long one-line paragraphs.
- **Models:** list every instance of each changed `.model.json` (className counts, Attachments, Anchored) and grep for Script, LocalScript, ModuleScript, Source and asset ids.
- **Verdict:** `gh api repos/derekburnz/Clean-a-Cat/issues/N/comments -F body=@file`. PASS, CHANGES NEEDED or SAME_CODE with the head sha, then Restart, QoL and Sync lines, then the Claude Code footer.
- **Arm:** `gh api -X PUT .../pulls/N/ccr/auto_merge -f merge_method=MERGE`. On HTTP 422 "clean status", merge directly: `-X PUT .../pulls/N/merge -f merge_method=merge -f sha=<full head>`.
- **Library PRs** (documents only, now on the game repo under `library/`; issue 2084) need no full review: read, then arm auto-merge. Their checks pass in about a minute and they start no dev publish.
- **Page video check:** ffprobe for size and length, `ffmpeg -af volumedetect` for sound, a 2 fps contact sheet, then crops of the HUD corners. Fails: a Robux price, sale badge or coin count in frame, usernames, chat, Studio UI or cursor, added text or logos, music that is not ours.

## 5. Image gate and uploads
- Rules: `image-gate.md` beside this file. Make a sheet per picture at full size, 48 px and 24 px plus a silhouette, and check alpha min is 0.
- Gate PR: `bash games/clean-a-cat/tools/newbranch.sh`, append `sha256  path` lines to `.github/upload-allow.txt`, commit, run prepush, push, open the PR via the API, ready for review. A gate PR whose title starts `Upload gate:`, from any `claude/` branch, that only adds lines merges by itself when its checks are green (issue 2089) (off switch: repo variable UPLOAD_GATE_AUTOMERGE=false).
- Upload after the gate PR and the art PR are both merged: dispatch `upload-asset.yml` with `ref=main`, `inputs[path]` (comma separated) and `inputs[type]=Image`, one run at a time, then read the ids from the job log with `grep -o 'Uploaded .* as Image [0-9]*'`.
- **Honest note:** `image-gate.md` says at most four images per run. On 2026-12-08 I uploaded 10 and then 19 in single runs, and both went through. Derek allowed up to 20 a run on 2026-12-08; the limit is now 20.

## 6. Prepush in a cloud thread
Run `games/clean-a-cat/tools/prepush.sh > log 2>&1; echo EXIT $? >> log` in the background, then wait in the foreground (a loop of `grep -q '^EXIT' log`) inside the same turn; a background run dies a few minutes after the turn ends. It takes 12 to 25 minutes.
