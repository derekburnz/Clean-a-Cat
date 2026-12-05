# Coordinator handoff (cold start), 2026-12-04

Written for a brand new project with no memory. Read the project instructions and the memory copy first, then this, then Coordinator.md.

Note: Coordinator.md is partly out of date. There is no Planning-Agent and no library/Setup folder. Working rules are at library/Working-Rules.md and the roster at library/Roster.md. Where Coordinator.md and the project instructions differ, the project instructions win.

## Why this file exists
Derek, 2026-12-04: "After done with everything do a sync to the game repo and library repo with a handoff file in the library repo so that I can just say go through the read me of that repo and attach the 2 to a new project so I can delete this project". The new project will have only Clean-a-Cat and Clean-a-Cat-Library attached.

## Setting up the new project
- Project instructions: the text in Coordinator/archive/project-instructions-2026-12-01.md was the text; memory/project-instructions.md is now current, checked word for word on 2026-12-04. Derek pastes it in Project settings.
- Memory: copy the library memory copy into project memory.
- Threads: the 7 roles are Gameplay-Engineer, Design-Agent, Review-QA-Agent, Motion-FX-Agent, Model-Agent, Growth-Agent, Sync-Agent. Start one only when Derek says so in his own words. In a new project that means asking him once for the go-ahead to start the 7.
- Roblox-Asset-Library and Roblox-Game-Template will not be attached unless Derek adds them. Both are public, so they can still be read.
- Sync-Agent needs Remote Control on the PC DESKTOP-DFOGFG7, folder C:\Users\Derek\Downloads. Derek must approve it again in a new project.

## How the coordinator works here
- Derek writes short notes in project chat and does not read threads. Every result, question and blocker comes back to project chat.
- Each Derek note becomes a GitHub issue. Design-Agent files it, then Derek gets the issue number back in chat.
- Routing: features, bugs, CI, publish and switches go to Gameplay-Engineer. Looks, wording, numbers and decisions go to Design-Agent. PR review, issue cleanup and test plans go to Review-QA-Agent. Animation, effects and sound go to Motion-FX-Agent. Models, areas and pictures go to Model-Agent. Stats, store page and the go-live checklist go to Growth-Agent. Studio on the PC and library and memory sync go to Sync-Agent only.
- After a dev publish post one line on what is new and tell him to rejoin on a new server.
- Reviewed PRs merge to dev without asking. Nothing goes live without Derek's OK.
- Writing to Derek: answer first, brief, plain words, no emojis, no dashes, no Oxford commas, no decision cards, plain options with a pick. Explain a Roblox concept the first time it comes up. Times in Eastern.
- When he is away, hold updates and send one catch up post with On dev to test, Still working and Needs you.

## Current priorities (2026-12-04)
Stage is BUILD. Planned launch around 2026-12-10. No event or Christmas work until Derek says.
1. Customer rework, issue 1579 (top priority, led by Gameplay with Motion-FX and Model).
2. Counter cats, issue 1595 (Motion-FX).
3. First session: 1604 calm first minute and 1583 first-time finger. Built and on in dev, each needs one new save check in Studio.
4. Phone polish: 1598 overlaps and 1605 wash view leftovers.
5. Performance: 1490 street over the triangle budget on phones.
6. Not blocking: 1581 guide quest side panel, 1654 real spa supply pictures.
7. Parked: 1573 skill tree, 1542 template update, 1437 nightly smoke test.
18 issues were open and no PRs were open at 10:45 AM Eastern on 2026-12-04.

## Found in Studio on 2026-12-04
- Crate chance list fits on a small phone. Customers and counter cats looked steady.
- A rub that starts just beside the cat's face does not clean it (1606).
- On a small phone the Lucky Day pill covers the Pets button (with Gameplay).
- New save checks (1604, 1583, intro camera, guide quest) were still waiting on Derek allowing Roblox Studio screen control at the PC.

## Waiting on Derek
- 1236 test Robux purchases and odds on dev (critical).
- 1448 policy review before go-ahead (critical).
- 1450 go-live checklist dry run, 1451 returning player check, 1442 read the first-session funnel.
- 1490 his call on what to cut from the street.
- 1322 helper's loaf, QA thinks it is good enough for launch.
- Cat stretch tips the cat about 26 degrees: keep or tone down. Coordinator's pick is tone it down.
- Allow Roblox Studio screen control on the PC.
- New note 2026-12-04: he does not like the green pick up cat buttons and wants them redesigned to fit the game theme. With Design-Agent, issue number still owed to him.

## Standing calls
All of Derek's standing calls with dates are in project memory (launch sale price, Starter Pack countdown, no A/B testing, UI must read from pictures for little kids, Studio machine, merge rule and more). Read it in full. Do not restate them from this file.

## Traps
- A decision card in project chat can open a stray thread. Ask in plain text.
- An open Studio window on the dev place blocks the dev publish. Close Studio after every run.
- Studio reads its own switch store, not dev's. Compare before trusting a Studio result.
- Cloud threads cannot delete GitHub branches.
- GitHub login 2573351 is not a collaborator. Never assign it or request its review. Only derekburnz works on GitHub.
- Never write thread ids or secrets into the repos or memory.
