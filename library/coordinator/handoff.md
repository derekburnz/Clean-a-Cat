# Carry on from another Claude plan

Read this when you are new here and the last Claude plan has stopped: its chats, project memory, shared folder and scheduled tasks are out of reach, and GitHub is all there is. It names no version, issue or date that goes stale: GitHub always has the newest state, and section 3 says where to look (issue 5012).

## 1. First steps, in this order
1. Read `AGENTS.md`, `library/_shared/rules.md` and `library/coordinator/CONTEXT.md`. `CLAUDE.md` loads by itself.
2. List open issues and open pull requests. Each issue being worked on has a comment that says where it stands: what is done, the branch, what is left and how to check it. Read the newest one.
3. Do the work in this order: a live push that is under way, crashes and new players on phones, open pull requests, looks in Studio that were skipped, the other open issues.
4. Claims of the old plan no longer hold. Once it has stopped, take an issue with `bash games/clean-a-cat/tools/claim.sh <issue> <who> --take-over`. While both plans run, leave claimed issues alone.
5. An old branch is `claude/project-thread-<six letters>`. If your session may push only to its own branch, start that one from the old branch (`git checkout -B <yours> origin/<old>`), open a new pull request and close the old one with a link.

No pull request is signed off by the session that wrote it. With no Review-QA thread running, start a second session with `library/areas/review-qa/CONTEXT.md` and let it review.

## 2. What the new plan must connect
| What | Who | Needed for |
|---|---|---|
| The Claude GitHub App with write access to `derekburnz/Clean-a-Cat` (also `Roblox-Asset-Library`, `gemini-connector`, `Cat-Cafe`) | Derek | everything |
| A Claude project with `library/memory/project-instructions.md` pasted as its instructions; steps in `new-project.md` | Derek pastes | the coordinator and thread setup. A plain Claude Code session on the repo works too: `CLAUDE.md` loads there |
| The Claude desktop app on Derek's PC, signed in to the new plan, with Remote Control allowed for the Downloads folder | Derek | Studio tests, recordings, Blender on the PC (`library/areas/sync/studio-pc.md`) |
| Network access to `uploads.buffer.com` and `www.instagram.com` in the cloud environment | Derek | social posts and reel research only |
| Connectors and plugins: Buffer, Claude in Chrome; `roblox-dev`, `design`, `obsidian`, `brightdata-plugin` | Derek | social posts, his signed-in browser; the plugins are extras (`library/_shared/skills.md`) |

**Nothing to set up for Roblox.** The keys are GitHub secrets of this repo and do not belong to a Claude plan: `ROBLOX_PUBLISH_KEY`, `ROBLOX_GROUP_KEY` and `OWNER_KEY`. Publishing, switches, uploads and health reads work from GitHub Actions as before (`library/_shared/ids-and-secrets.md`).

## 3. Where things stand
**Everything left is in the open issues and pull requests.** The newest comment on each says what is done, what is left and how to check it.

| To know | Look at |
|---|---|
| What is live and what is on dev | `bash games/clean-a-cat/tools/opencloud/versions.sh` |
| Whether a live push is under way | the newest `publish` and `live-when-ready` runs, and the open issue about the live update |
| Which switches differ between dev and live | `flags.yml`, action `compare` |
| What waits for a review | open pull requests, and the claims on open issues |
| What was decided last | `ls docs/decisions \| tail` |
| Crashes and script errors in live | `health.yml` with `errors` on |

A fix that went out without a Studio check keeps its issue open until somebody has looked at it. Play it once in Studio. If it is wrong, turn that one switch off in live; no publish is needed.

## 4. How a live push goes
Skill `merge-and-publish` has every step. In short:
1. `bash games/clean-a-cat/tools/full-pass.sh` names the newest main commit with a full check pass. None: start `check.yml` with that `commit`, about 90 minutes.
2. `publish.yml`: `target` live, that `commit`, `restart_servers` false, and Derek's words in `owner_go_ahead`: "live freeze is ended just don't force restart" (2026-12-25).
   `live-when-ready.yml` does this step and the next by itself once the check is green (#4640).
3. `flags.yml`: `target` live, `action` set, the switches the push carries. The log must read `name = true (ON in every server)` for each.
4. `live-save-fixture.sh` with the new commit, in a small pull request.
5. A few hours later `health.yml` with `errors` on and the new `version`.

Never restart servers. That needs fresh words from Derek for that one restart.

## 5. Switches off in live on purpose
Before you turn on a switch that is off in live, read its two homes: its line in `docs/growth/go-live/<key>.md` (when it may go on) and `games/clean-a-cat/tools/opencloud/dev-switch-hold.txt` (off for good or on hold, with Derek's reason). `clawNails` never goes on: it is the likely cause of the purple screen crash on phones (#4598). `starterAlways`, `ownerTest` and `figureWatch` are for dev only.

## 6. Derek's newest rules
His rules from 2026-12-25, as his coordinator passed them on (not his exact words). The first three are also in `library/_shared/rules.md`.
- Finished, checked work goes to live with no ask, never with a forced restart. Tracking that only counts players goes at once.
- Never ask him to test or decide unless it costs money. Posts to him are a few bullets, each one sentence or less.
- An issue closes once its fix is merged and checked working, not at the merge alone.
- Few Starter Pack opens is normal. Do not report it.
- Bright Data may be used; paid use of it needs his yes. So do paid pictures. Never accept Google Flow's rights agreement unless he says so.
- Never close or restart Chrome on his PC.
- Studio check: run it in your own Remote Control session on the PC. Ask the thread using Studio first, one at a time. Sync-Agent only matches the Studio copy. Two sessions in Studio at once collide.

## 7. Scheduled tasks to make again
They live in the old plan. Turn them off there before you make them here, or the work runs twice.

| Name | When | What it says |
|---|---|---|
| Setup audit | 4:49 AM ET on days 1, 4, 7 and so on to 28 | "Follow the section Setup audit, every 3 days, of the skill routine-upkeep, from the newest main. If the section is missing, say so in one line and stop. Send the coordinator one short report, or nothing if nothing is found." |

The coordinator does these without a stored task, each counted from its last write up (`docs/reviews/` for the repeat pass): the idle check while work is open (`CONTEXT.md` section 5), the tidy pass every 3 days (section 6), the repeat pass every 7 days (section 6b) and a batch of old switches out of the code every 7 days (skill `routine-upkeep` section 9, counted from the newest merged PR titled "Old switches out").

Planned social posts sit in Buffer and go out by themselves.

GitHub runs these itself, with no Claude plan: the nightly full check, the nightly dev check, the vault report, the feedback read, the badge count, the claims check, the hourly publish and full check watch. When one opens an issue, skill `routine-upkeep` says how to clear it.

## 8. What is not on GitHub
These stay in the old project. Derek should still be able to open it there after its usage has run out:
- the shared folder's pictures and videos: before and after sheets, the store page video, ad pictures. An issue that needs one says which, and most can be made again with the script it names
- Derek's saved answers and private growth notes with money numbers, kept out of this public repo on purpose
- project memory newer than the copy in `library/memory/`. Decisions of the last day are the newest files in `docs/decisions/` and in the issues

Moved into the repo on 2026-12-25: the tools that play the real server in the cloud (`library/areas/review-qa/tools/server-play/`) and the lists of uploaded picture ids (`library/areas/review-qa/upload-ids/`).
