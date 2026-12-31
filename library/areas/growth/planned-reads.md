# Planned reads and dated jobs

Work that is built and passed, where only a dated look or a dated job is left. It took the place of issue 5096 on Dec 30, 2026, when Derek asked to clear the open issues. Every issue named here is closed, unless its line says open.

**How to use it**
- The owner thread has a scheduled task for each line, unless the line says otherwise. Scheduled tasks die with the project: if it is remade, set them again from here. If the owner thread is gone, the coordinator gives the line to another one.
- Write the answer as a comment on the issue the line names, in words only: this repo is public, so never a number of players, a player or money.
- Good: the line comes out of this file. Bad: open the issue again and tell the coordinator.
- Reads run `health.yml` on main, target live, one run at a time. How to read the lines: `playbooks/funnels.md`. Leave out the newest two hours. Times are ET.

## Dated job: end the launch sale
**Sunday, Jan 3, 2027, 7:01 PM. Owner: "Improve how the game sells". Issue 5147.** The scheduled task "End the launch sale: regular prices" is set and holds these steps:
1. Check that no newer word from Derek changes the plan. He approved "Regular prices on Jan 3" on Dec 29, 2026: "go with your recomended for all".
2. Run `store-setup.yml` from main, action `regular-prices`, first as a plan (no `confirm`). Compare it with `src/shared/SaleRules.luau`. The plans of Dec 29 matched for [dev](https://github.com/derekburnz/Clean-a-Cat/actions/runs/52570969928) and [live](https://github.com/derekburnz/Clean-a-Cat/actions/runs/52570982601).
3. Run it with `confirm` yes on dev, then on live with Derek's words above in `owner_go_ahead`.
4. Run `list` on both and read every price back. Second Builder stays off sale on live. The looks packs and the Cat Pass stay 199, Every Pass stays 399.
5. The Shop on dev shows no struck price and no sale tag.
6. Comment the result on 5147. If a step fails, open 5147 again and tell the coordinator at once: the game said the sale ends that day. Never extend the sale or start another right after it.

## Reads
Derek leaves the game as it is after the last updates (Dec 31, 2026), so the reads that only guide new work came out unread: 4711, 4685, 5142 with 5386, 5300, and 5318 with the week after the sale. Their steps stay on those closed issues.

| When | What | Owner | Good, bad and how |
|---|---|---|---|
| Dec 31, 5:40 PM | Longer scrub, foam and rinse (5160), `washThorough` back on since Dec 30, 5:25 PM | "Watch live updates for problems" | [Steps](https://github.com/derekburnz/Clean-a-Cat/issues/5160#issuecomment-8225574536). On for less than a day: read it a day after it went on |
| Dec 31, 6:35 PM | Use Bubble Shampoo (5353, `shampooGift`), Daily gift (5354, `recapDaily`), shorter Foam up (5331, `foamFirst`) | "Find and fix new player funnel gaps" | Before 7 PM: single hours of Dec 30 may be gone after it. `quest_steps_v1` for the two quests; `wash_v4`, first session, scrubbed to foamed for 5331. Good: fewer lost at the step than before |
| Jan 1, 12:50 AM | A tap is enough for the bow and the photo (5397, `bowEasy`, live since Dec 30, 9:06 PM) | "Find and fix new player funnel gaps" | `wash_v4`, first session, brushed to bow tied and to the photo. Good: no worse than Dec 29 |
| Jan 1, 12:50 AM | One tap hires Jo (5168, `recapHireIn`, `recapHireNow`, live since Dec 30, 10:42 PM) | "Find and fix new player funnel gaps" | `hire_jo` in `goals_v4`, tablets apart, against Dec 29 and 30. Good: fewer lost |
| Jan 1, 11:30 PM | The daily come back message (5299), and the shared memory after a busy evening (5408, open) | "Fix full come back message memory" | Messages go out since Dec 31. Left to see: a join pays what the message said ([steps](https://github.com/derekburnz/Clean-a-Cat/issues/5299#issuecomment-8225553881)), and no "memory would exceed" or "could not queue" from version 151 or newer |
| Jan 4, 10 AM, then Jan 6, 7:20 PM | Cat Pass season 2 starts (4769) | "Clear all open issues" | [Three points](https://github.com/derekburnz/Clean-a-Cat/issues/4769#issuecomment-8159853036). Bad: turn `catPassPaid` off and tell the coordinator at once. Never roll live back past version 126 after the start: older builds wipe its progress |
| No date: a few hours after each of the next two pushes to live after version 154 | Roblox refuses none of our own counts (5415, `countQueue`, on since Dec 31, 2:49 PM) | "Push merged fixes to live", with the push; no scheduled task | `health.yml` with `errors` and `version` set to the new one, then with `since` at the first full hour after the push. Good: "error, server, no script of ours named: other" is not marked with the new version, so no "sent too many events". Version 154 was clean. Counts "past Roblox's limit" in the line "Our own counts" were sent, not dropped: bad only when the words come back too. Bad: open 5415 again, and record what filled the minute before a player left |

## Switches to read back on in live
"Push merged fixes to live" writes the minute on the issue, "Sync-Agent" takes the line out.
- Nothing is waiting.
