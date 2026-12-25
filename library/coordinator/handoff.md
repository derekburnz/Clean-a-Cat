# Carry on from another Claude plan

Read this when you are new here and the last Claude plan has stopped: its chats, project memory, shared folder and scheduled tasks are out of reach, and GitHub is all there is. Written 2026-12-25, last brought up to date at 5:45 PM ET. Anything GitHub shows newer than that wins over section 3.

## 1. First steps, in this order
1. Read `AGENTS.md`, `library/_shared/rules.md` and `library/coordinator/CONTEXT.md`. `CLAUDE.md` loads by itself.
2. List open issues and open pull requests. Each issue being worked on has a comment that says where it stands: what is done, the branch, what is left and how to check it. Read the newest one.
3. Do the work in this order: the live update (#4662), pull requests that passed review but did not merge, pull requests waiting for review, pushed branches with no pull request, the rest. Section 3 names each.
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

## 3. Where things stand (5:45 PM ET)
- **Live** is version 122 since 5:25 PM ET, commit `738d088a1`, with all its switches on since 5:36 PM ET and no restart (#4571, closed). Servers that were already running keep 121 until they empty. **Dev** follows main by itself after each merge. For the newest facts run `bash games/clean-a-cat/tools/opencloud/versions.sh`: versions, what live still lacks, and every switch that differs.
- **The next live update** is #4662: commit `76d31b2a9`, expected about 7 PM ET. It waits only on its full check, [run 51855830795](https://github.com/derekburnz/Clean-a-Cat/actions/runs/51855830795). The issue lists its switches and what to look at first. `mainQuestPays`, `arrowGate`, `washNear` and `clawParts` stay off in live until their Studio checks pass.
- **What merges after that commit** goes in the update after it, the same way: so far `trueBrown` (#4628) and the fix for windows that loop with bigger text (#4659).
- **The purple screen crash** is #4598. The likely cause is off in live, and #4662 takes it out of the code; whether that cured it is not proven yet.
- **Derek's order that day:** "Focus on finishing the most important tasks, specifically for mobile and crashes, etc., and push those to live ASAP". Ads are running, so new players on phones come first.

### Open pull requests
All are built. "Conflict" means: merge main into the branch, keep both sides, run `prepush.sh`, get a quick review of the new head. GitHub shows the newest state of each.
- Passed review: #4667 (goal card's measuring number, #4574), #4670 (no "Quest done" pop-up, #4635), #4671 (vault pages, one call per line).
- Passed review, then a conflict: #4655 (more room in the Shop), #4661 (a live push that finishes by itself), #4631 (quest funnel).
- #4631 holds #4618 too, so close #4618 once #4631 is in. `crateGoalGone` goes on in live only when both are in live's build.
- #4666 (Starter and group tiles beside the money, #4579): Review-QA asked for one change, the menu names at the largest text on the smallest phone.
- #4669 lets the Cat Pass page's pictures upload. The page itself is branch `claude/project-thread-r8z9bd` with no pull request yet (#4616).

### Not started
#4652 (New! tag over the prize picture), #4624 (retire old switches), #4657 (dirty cat card pictures in true brown, after #4628 is on dev).

## 4. How a live push goes
Skill `merge-and-publish` has every step. In short:
1. `bash games/clean-a-cat/tools/full-pass.sh` names the newest main commit with a full check pass. None: start `check.yml` with that `commit`, about 90 minutes.
2. `publish.yml`: `target` live, that `commit`, `restart_servers` false, and Derek's words in `owner_go_ahead`: "live freeze is ended just don't force restart" (2026-12-25).
3. `flags.yml`: `target` live, `action` set, the switches the push carries. The log must read `name = true (ON in every server)` for each.
4. `live-save-fixture.sh` with the new commit, in a small pull request.
5. A few hours later `health.yml` with `errors` on and the new `version`.

Never restart servers. That needs fresh words from Derek for that one restart.

## 5. Switches off in live on purpose
| Switch | Why | On again when |
|---|---|---|
| `clawNails` | likely cause of the purple screen crash (#4598) | never |
| `clawParts` | the new claws, merged in #4634 | somebody has looked at the claw step in Studio |
| `mainQuestPays` | Main Quests pay by themselves (#4575); in the build of #4662 | its Studio check passes. Keep `questTapClaim` on with it |
| `arrowGate` | arrows that wait until a thing can be done (#4607); in the build of #4662 | its Studio check passes |
| `washNear` | wash camera closer on phones (#4629); in the build of #4662 | its Studio check passes |
| `stashBack` | nobody has watched it work for an hour | its line in `docs/growth/go-live/` is met |
| `doorLead` | its arrow stayed up through later quests | `questArrow` is on (it is since 5:36 PM ET) and no server runs 121 |
| `joinBreath` | empties the Build window on servers without `readyFirst` | no server runs 121 |
| `rareShout` | Derek: no pop-ups for other players' finds (#4573) | never |
| `firstClaimArrow` | waits for numbers of 2026-12-26 or later (#4475) | they show players miss the first Claim |
| `firstSure`, `soundTidy` | first session changes, not yet checked for live | their lines in `docs/growth/go-live/` are met |
| `helperRow`, `openingReplay`, `recapBeforeAfter`, `starterNoClock` | older calls, reasons in `dev-switch-hold.txt` | never |

`starterAlways`, `ownerTest` and `figureWatch` are for dev only.
`stashMore` is **on** in live since 2026-12-25, 3:32 PM ET. It roughly halves the models a phone holds. Turn it off if cats, stands or spas go missing.

## 6. Derek's newest rules
His rules from 2026-12-25, as his coordinator passed them on (not his exact words). The first three are also in `library/_shared/rules.md`.
- Finished, checked work goes to live with no ask, never with a forced restart. Tracking that only counts players goes at once.
- Never ask him to test or decide unless it costs money. Posts to him are a few bullets, each one sentence or less.
- An issue closes once its fix is merged and checked working, not at the merge alone.
- Few Starter Pack opens is normal. Do not report it.
- Bright Data may be used; paid use of it needs his yes. So do paid pictures. Never accept Google Flow's rights agreement unless he says so.
- Never close or restart Chrome on his PC.
- Studio check: run it in your own Remote Control session on the PC. Ask the thread using Studio first, one at a time. Sync-Agent only matches the Studio copy. This is newer than what `library/areas/sync/CONTEXT.md` and `rules.md` say, until #4671 is in. Two sessions in Studio at once collide.

## 7. Scheduled tasks to make again
They live in the old plan. Turn them off there before you make them here, or the work runs twice.

| Name | When | What it says |
|---|---|---|
| Setup audit | 4:49 AM ET on days 1, 4, 7 and so on to 28 | "Follow the section Setup audit, every 3 days, of the skill routine-upkeep, from the newest main. If the section is missing, say so in one line and stop. Send the coordinator one short report, or nothing if nothing is found." |

Once each, by hand or as a task:

| When (ET) | What |
|---|---|
| Dec 25, about 7 PM | The live update of #4662 is out with no restart: read "Published version" in the `publish` run, then its switches |
| Dec 25, from 4:30 PM | `health.yml` on live, `since` 2026-12-25T19:14Z: washes, first quest, Shop, booth, crashes, saves, and the line "Group joins (group_v1)". If that line says bad, turn `groupAsk` and `groupCrates` off together. Again with `errors` on and `version` 122: are the freezes gone (`lookOnce`, `inkSpread`) and did "called itself too deep" fall (`settleLoop`)? |
| Dec 26, 2:47 PM | Derek asked for this: playtime by device (phone, tablet, PC, console), which devices meet problems more often and where they leave in the funnels, and players by country and gender. From Creator Hub analytics and our funnels, grouped numbers only, never in this public repo. Compare phones before and after the crash fix. Start a fix for each clear device problem |
| Dec 26 on | The numbers that decide `firstClaimArrow` (#4475) |
| Dec 26, 27, 28 and 29, 4:20 PM | The day's planned video posts went out. They sit in Buffer and post by themselves; look there and send Derek the links |

The coordinator does these without a stored task: the idle check while work is open (`CONTEXT.md` section 5), the tidy pass every 3 days (section 6, next one due 2026-12-26) and the repeat pass every 7 days (section 6b, next one due about 2026-12-31).

GitHub runs these itself, with no Claude plan: the nightly full check, the nightly dev check, the vault report, the feedback read, the badge count, the claims check, the hourly publish and full check watch. When one opens an issue, skill `routine-upkeep` says how to clear it.

## 8. What is not on GitHub
These stay in the old project. Derek should still be able to open it there after its usage has run out:
- the shared folder's pictures and videos: before and after sheets, the store page video, ad pictures. An issue that needs one says which, and most can be made again with the script it names
- Derek's saved answers and private growth notes with money numbers, kept out of this public repo on purpose
- project memory newer than the copy in `library/memory/`. Decisions of the last day are in `docs/decisions.md` and in the issues

Moved into the repo on 2026-12-25: the tools that play the real server in the cloud (`library/areas/review-qa/tools/server-play/`) and the lists of uploaded picture ids (`library/areas/review-qa/upload-ids/`).
