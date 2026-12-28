# Carry on from another Claude plan

Read this when you are new here and the last Claude plan has stopped: its chats, project memory, shared folder and scheduled tasks are out of reach, and GitHub is all there is. Written 2026-12-25, last brought up to date at 8:20 PM ET. Anything GitHub shows newer than that wins over section 3.

## 1. First steps, in this order
1. Read `AGENTS.md`, `library/_shared/rules.md` and `library/coordinator/CONTEXT.md`. `CLAUDE.md` loads by itself.
2. List open issues and open pull requests. Each issue being worked on has a comment that says where it stands: what is done, the branch, what is left and how to check it. Read the newest one.
3. Do the work in this order: the live push (#4662), the looks in Studio that were skipped, the open pull request, the other open issues. Section 3 names each.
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

## 3. Where things stand (8:20 PM ET)
The old account reached its limit on 2026-12-25, and its threads closed after writing down where they stopped. **Everything left is in the open issues.** The newest comment on each says what is done, what is left and how to check it. Claims may be taken over.

- **Live push: #4662.** Its newest long note has every step, the switches, what runs by itself and what to do if it stops. Read it before anything else. When this was written live was version 122 (commit `738d088a1`), and a waiting run was set to publish `8b5f0e917` and turn its switches on by itself once the full check is green. That commit is on main.
- **What is live now:** `bash games/clean-a-cat/tools/opencloud/versions.sh`. Trust it over this page.
- **After that push:** read the script errors and the funnels (#4686), then start the third update, whose steps are on #4662 too.
- **Several fixes go out without a Studio check.** Derek asked for a final push of everything done, so these passed only the automatic tests: `arrowGate` (#4607), `washNear` (#4629), `trueBrown` (#4628), `mainQuestPays` (#4575), `questQuiet` (#4635), `feedbackSender` (#4603), `seatApart` (#4636), `emptyLeaves` (#4633), and `shopRoomy` (#4615) in the third update. Play each once in Studio. If one is wrong, turn that one switch off in live; no publish is needed. Its issue stays open until it was looked at.
- **The purple screen crash** is #4598. The likely cause is off in live; whether that cured it is not proven yet.
- **Derek's order that day:** "Focus on finishing the most important tasks, specifically for mobile and crashes, etc., and push those to live ASAP". Ads are running, so new players on phones come first. Next after the push: #4685 (slow devices stand still while the screen loads).
- **The one open pull request** is #4681 (small words at their real size on phones, #4517). Its newest version needs a review.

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
Where this list and the newest note on #4662 differ, #4662 is right.

| Switch | Why | On again when |
|---|---|---|
| `clawNails` | likely cause of the purple screen crash (#4598) | never |
| `clawParts` | the new claws, merged in #4634 | somebody has looked at the claw step in Studio |
| `keepFull` | lists keep their height (#4677); in the build of #4662 | its line in `docs/growth/go-live/` is met |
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
| Dec 25, about 9 PM | The live update of #4662 is out with no restart: read "Published version" in the `publish` run, then its switches. Then read the live script errors once and check that new players still pass the first quests (`goals_v3`); if not, turn `mainQuestPays` off |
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
- project memory newer than the copy in `library/memory/`. Decisions of the last day are the newest files in `docs/decisions/` and in the issues

Moved into the repo on 2026-12-25: the tools that play the real server in the cloud (`library/areas/review-qa/tools/server-play/`) and the lists of uploaded picture ids (`library/areas/review-qa/upload-ids/`).
