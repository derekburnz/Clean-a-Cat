# Studio asks to hand the RC session once Derek allows the card (2026-11-28)

1. Helper wash: use PR 1149, branch claude/project-thread-7y3207, head 02c3652 (not 1f36169). Results to Review-QA and Motion-FX.
2. loafCarry player carry (Review-QA): local place from main, loafCarry on, R15 and R6, forearm hold like Suds's loaf, no float or clip, walk and drop at a tub, helpers keep the old hold, console. Results to Review-QA.
3. Shop Buy buttons (Design-Agent, PR 1151 / issue 1150, only once merged to main): launchSale and shopRevamp on, Shop on iphone_13 and the smallest phone frame. Four side cards' green Buy buttons: both prices inside the green, struck regular price shows its strike line. One screenshot per frame. Results to Design-Agent.
4. Issue 1153 held dirt (Review-QA): local place from main, loafCarry and heldDirt on, qaWalkNamed only. Level 1 customer cat in arms shows only muddy paws and brow smudge; level 4 shows full coat; a helper fetching a level 1 cat holds a level 1 copy. Second client view (after PR 1156) is not testable on a local place (one player): say not tested. Pass: levels match the counter cat, no new console errors. Results to Review-QA.
   Update from Review-QA: try Test > Clients and Servers > Local Server with 2 players for the second client view (unsaved place). Screen control for Studio was denied before, so if it can't be started from MCP or script, mark the line not tested.
5. Issue 1140 no-blush pictures (Review-QA, once PR 1160 is on main): local place from main. Helper and Helpers HUD buttons, Jo, Sam and Lou portraits in the Helpers window, Second Builder and Extra Worker shop cards: all 7 draw the new pictures, no pink cheeks, no bun on the two-helper button. A blank tile right after publish means moderation, so recheck later. Pass: all 7 draw with no blush. Results to Review-QA and Design-Agent (same check, PR 1160 merged).
6. PR 1162 idle cat poses (Motion-FX, issue 1139, switch catIdles): local place from main if merged, else the PR head. From the play camera: carrier, counter, stand and hotel cats change pose every 9 to 16 s with a smooth ease; only lying or sitting poses in carriers and on stands; lick puts the paw over the muzzle (compare /mnt/project-files/Model-Agent/idle-poses-1139/lick_Tux.png, or the library copy); loaf and sleep rest on the floor with no float or sinking; a customer walking in with a posed carrier cat shows no drift; a picked-up cat shows its normal carry; Reduce Motion holds one pose; no console errors. Results to Motion-FX.
   Also for Review-QA (same run, PR head cc947b2 if not merged): pass rule 1) counter, carrier and hotel cats change pose every 9 to 16 s with paws on the floor, no slide or jitter, including a carrier carried by a walking customer; 2) lick paw at the mouth; 3) pick-up mid-pose gives the normal held loaf; 4) a clean cat on a helper's stand uses only loaf, sleep, sit, lick or doze; no new console errors. Results to Review-QA and Motion-FX.
Note 00:32 UTC: Motion-FX says PRs 1149 and 1162 merge now. If they are on main when the session starts, run both from the local place built from main (Studio rule: local places only, not the dev game).
Handed to the RC session 2026-11-29 14:55 UTC (all items above).
7. (Gameplay ask) Try to repeat: a newcomer vanishes about 3 s after appearing when a helper takes its cat while the customer is still walking in. If it repeats, note steps for an issue.
7 replaced: issue 1167 / PR 1168 helperSettle check on newest main (helperSettle, helperFetch, counterCrate on): helper waits until crate down and cat sits, newcomer never vanishes, no new errors. Results to Review-QA.
8. Helper wash rerun after PR 1170 on main: lines 1 to 4 plus head lowest point, gap and lean angle. Pass: brush within 0.15 of coat, towel on coat, shampoo over back, head clear. Results to Motion-FX and Review-QA. (sent 15:33 UTC)
9. Leftovers (sent 15:40 UTC): level 1 player carry; idles hotel, lick paw, mid-pose pick-up, Reduce Motion. Results to Review-QA and Motion-FX.
10. Issue 1172 / PR 1173 Shop Buy stacked strike on iphone_7 (sent 15:43 UTC). Results to Review-QA and Design-Agent.
11. Issue 1171 / PR 1174 counterDirt check (sent 15:48 UTC). Results to Review-QA.
12. Reruns when heads merge (Review-QA 15:55 UTC): 1178 R6 hold, the 1170 follow-up (Motion-FX: _Body spots), 1174 counterDirt (item 11), 1176 idles Reduce Motion (sent), 1177 recap. Need check lines for 1178 and 1177.
   1178 and 1177 lines sent to RC 15:56 UTC.
13. 1174 counterDirt now runnable; 1153 recheck after PR 1179 (level 1 within 0.5 s, levels 2-4 unchanged, re-pickup, console). Sent 16:00 UTC. Results to Review-QA.
14. Helper wash rerun after PR 1180 (65c9baf) on main, nearest part per tool. 1178 runnable now. Sent 16:00 UTC.
15. Helper wash rerun after PR 1181 (67b60a7) on main: lines 1-5, nearest part per tool, room rays, step and lean per helper. Sent 16:23 UTC. Results to Motion-FX and Review-QA.
16. PR 1184 firstPreload runs started 16:45 UTC (e265ba4). 17. Helper wash rerun after PR 1186 (118e0f4), helperWash on locally. Sent 16:46 UTC.
18. PR 1188 bubbleTitle check queued 16:48 UTC. Results to Review-QA and Design-Agent.
19. PR 1187 (issue 1185) first-customer walk-out check queued 16:49 UTC. Results to Review-QA.
20. PR 1189 preload fix check queued 16:58 UTC. Results to Review-QA and Design-Agent.
21. PR 1191 window walk check queued 17:21 UTC. Results to Review-QA.
22. PR 1192 mirrored wash stands check queued 17:24 UTC (after 1191). Results to Review-QA and Motion-FX.
