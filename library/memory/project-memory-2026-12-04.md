# Clean a Cat memory

Full topic files: library repo memory/ (index memory/project-memory.md). This page holds only current key facts. Never save secrets. Never write thread ids here.

- Stage: BUILD. Focus is finishing the core game. No advent, Christmas or event work until Derek says (2026-12-01).
- Planned launch is around 2026-12-10 (Derek, 2026-12-02).
- Project move (Derek, 2026-12-04): "After done with everything do a sync to the game repo and library repo with a handoff file in the library repo so that I can just say go through the read me of that repo and attach the 2 to a new project so I can delete this project". Sync-Agent owns the sync and handoff file. The library README must point a brand new project to it. Tell Derek when it is safe to delete.
- Setup order for a new project (Derek, 2026-12-04): set up project memory and project instructions, then all threads with the proper model and effort from the library files, have each thread read its skills files, delete the starter thread used for setup, then tell Derek in the coordinator chat when done.
- Coordinator comms rule to try (Derek, 2026-12-04): "mainly only route important messages / anything I need to actually see to coordinator and keep it all very summarized and to the point in bulletin points explaining it like I am impatient and keeping it simple to minimize the reading I have to do in coordinator and not have to click into each thread as much". This replaces "lists only when asked" for coordinator posts.
- Library PRs (Derek, 2026-12-04, replying about Library PR 48): "u can auto merge everything else no need to wait for me". Coordinator's reading: library PRs may merge without him. Not anything to live.
- Outside Studio connector trial (community MCP from the research file): Derek will decide in the new project (2026-12-04).
- Derek, 2026-12-04: Studio can be used to test, "go through all", and "can continue with everything needed I am off pc". Roblox Studio screen control on the PC still needs his Allow at the PC.
- Threads: only the 7 role threads. Never start a new one without Derek's own words (he deleted an extra one 2026-12-01). No Planning thread.
- Design-Agent thread is back as of 2026-12-02 (Derek said "sure" to bringing it back). Design and wording proposals go to it again.
- Derek's launch calls (2026-12-02): keep the crossed-out regular price on the launch sale. The Starter Pack countdown is on at launch and is per player, not per server. The free gift pet rewards group join only, for now.
- Merges: on 2026-12-02 Derek wrote "merge all" in reply to the coordinator asking to merge PR 1497 and offering "if you also say that reviewed PRs can always merge to dev, I will stop asking each time". Coordinator's reading: reviewed PRs merge to dev without asking him each time. Not for on-hold PRs or anything to live.
- Derek said "go ahead with everything, make assumptions, go with your recommendations" (2026-11-28).
- Dev first: nothing goes live without Derek's OK.
- Derek tests in the published dev game on Roblox, not Studio (2026-12-02). Keep dev published and current.
- Ultra plan, so no model downgrades. GitHub login 2573351 is not a collaborator; never assign or request its review.
- Studio machine: the PC DESKTOP-DFOGFG7, folder C:\Users\Derek\Downloads (the clean-a-cat checkout sits inside it), always, not the laptop (Derek, 2026-12-03: "use the pc now and we are switching back to always using pc now instead of laptop"). This replaces the 2026-11-30 laptop choice. Same day he said Claude in Chrome and desktop are on "for any testing you might need go ahead", which lifts the 2026-12-01 hold on Studio testing.
- Open Cloud key is already saved as a GitHub secret.
- Before any push run bash games/clean-a-cat/tools/prepush.sh.
- Library reorganized 2026-12-01: working rules at library/Working-Rules.md, roster at library/Roster.md, Setup folder deleted.
- Since PR 1458 (2026-12-01) a new switch goes on in dev by itself on the next automatic publish. Do not run flags set by hand (only Gameplay does). See dev-switches-turn-on-themselves.md.
- To see the UI as dev has it (all switches on at once, which CI does not build), see dev-state-ui-gate.md.
- No A/B or split testing for now (Derek, 2026-12-02): "turn off all A/B or split testing not needed for now we will only use that to fix / look into issues down the line". All split switches stay off so every account sees the same game. See switches-2026-12-03.md.
- Process Findings page (artifact): Derek chose option B on all 12 ideas on 2026-12-02, filed as issues 1533 to 1544. In short: (1) docs only and switch off PRs may be reviewed by any thread that did not write them, Review-QA keeps code and UI. (2) any thread may arm auto merge on a PR Review-QA passed, live still on Derek's word. (3) small same area fixes may share one PR. (4) coordinator: each Derek note becomes an issue and he gets the number back. (5) coordinator: after a dev publish post one line on what is new and to rejoin. (6) test switches stay off on dev. (8) daily comment on claims quiet for a day. (9) clean old roles out of repo rules. (10) update the template after launch. (11) each new decision gets a "Template: yes or no" line. (12) next game ideas go through Design-Agent after launch, no new thread.
- Roblox-Game-Template is meant to be open sourced for anyone making a Roblox game (Derek, 2026-12-02). Nothing in it may be tied to a specific game or group: no Clean a Cat content, Creampuff Games, ids or account names.
- Cat cafe reference repo is https://github.com/derekburnz/Cat-Cafe (Derek, 2026-12-02). It is Derek's own game, Catch a Cat Cafe, so its work can be reused. Use it for customer movement and cat animations. Its customers guide and code are also in Roblox-Asset-Library main (PR 3).
- Derek turned on "Automatically delete head branches" and "Allow auto-merge" on all repos (2026-12-02).
- Cloud threads cannot delete GitHub branches (403). Deleting is Derek's, or needs a route he approves.
- UI rule (Derek, 2026-12-03): "remember little kids will play everything should be possible to be understood with images". Show bonuses and actions with small pictures, not text alone.
- Customer rework is the top priority (Derek, 2026-12-03, "the most important ongoing issue"): issue 1579, led by Gameplay-Engineer with Motion-FX and Model-Agent, done the Cat Cafe way and judged in the published dev game. Priority 2 is cats bugging out on the counter, issue 1595 (Motion-FX).
- Derek's notes go to Design-Agent to file as issues (coordinator's routing, 2026-12-03), then he gets the number back.
- An open Studio window on the dev place blocks the dev publish (HTTP 409 "Server is busy"), and a green publish run can be a skipped one. See studio-open-blocks-dev-publish.md.
- Growth-Agent owns the go-live checklist keys (agreed with Gameplay 2026-12-03). Other threads send Growth the new switch key and line instead of editing docs/growth/go-live-checklist.md.
- Studio playtests read their own switch store (CleanACat_Flags_dev), not dev's. It was 154 switches behind on 2026-12-03 and Gameplay brought it in step. Compare the two before trusting a Studio result. See studio-switch-store.md.
