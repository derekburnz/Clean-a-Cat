# Planned reads and dated jobs

Work that is built and passed, where only a dated look or a dated job is left. It took the place of issue 5096 on Dec 30, 2026, when Derek asked to clear the open issues. Every issue named here is closed.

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
| When | What | Owner | Good, bad and how |
|---|---|---|---|
| Each morning | Shop funnel, from tap to buy (4711) | "Watch live updates for problems" | `since` `2026-12-28T13:46`, line "Shop visits (shop_v2)". Good: it has named `prompt_shown` and `bought`, and no step is above the one before it. Bad: a step has more players than the one before it, or a Shop sale shows on Creator Hub and `bought` stays away for a day |
| Dec 31, 6 AM | The daily come back message really sends (5299) | "Watch live updates for problems" | [Steps](https://github.com/derekburnz/Clean-a-Cat/issues/5299#issuecomment-8225553881). Roblox's shared memory was full, so many messages were refused (issue 5408): judge it only after `comeBackStore` is on |
| Dec 31, 9 AM | iPhone and iPad players in the first minutes (4825) | "Watch live updates for problems" | [Pass lines](https://github.com/derekburnz/Clean-a-Cat/issues/4825#issuecomment-8156114020). Unsure or few players: again on Jan 3. Bad: next is a run on a real iPad |
| Dec 31, noon | Longer scrub, foam and rinse (5160), `washThorough` back on since Dec 30, 5:25 PM | "Watch live updates for problems" | [Steps](https://github.com/derekburnz/Clean-a-Cat/issues/5160#issuecomment-8225574536). On for less than a day: read it a day after it went on |
| Dec 31, 6:35 PM | Use Bubble Shampoo (5353, `shampooGift`), Daily gift (5354, `recapDaily`), shorter Foam up (5331, `foamFirst`) | "Find and fix new player funnel gaps" | Before 7 PM: single hours of Dec 30 may be gone after it. `quest_steps_v1` for the two quests; `wash_v4`, first session, scrubbed to foamed for 5331. Good: fewer lost at the step than before |
| Dec 31, 11:20 PM | A tap is enough for the bow and the photo (5397, `bowEasy`, live since Dec 30, 9:06 PM) | "Find and fix new player funnel gaps" | `wash_v4`, first session, brushed to bow tied and to the photo. Good: no worse than Dec 29 |
| Jan 1, from 1 AM | One tap hires Jo (5168, `recapHireIn`, `recapHireNow`, live since Dec 30, 10:42 PM) | "Find and fix new player funnel gaps" | `hire_jo` in `goals_v4`, tablets apart, against Dec 29 and 30. Good: fewer lost |
| Jan 1, 2 PM | 2x Coins on the wash recap (5142), with the count of when the row shows (5386) | "Improve how the game sells" | [Steps](https://github.com/derekburnz/Clean-a-Cat/issues/5142#issuecomment-8225517865). Bad: the row never shows |
| Jan 1, 9 PM | Which new players come back the next day (5300) | "Find and fix new player funnel gaps" | [Steps](https://github.com/derekburnz/Clean-a-Cat/issues/5300#issuecomment-8225547740) |
| Jan 4, 10 AM, then Jan 6, 7:20 PM | Cat Pass season 2 starts (4769) | "Clear all open issues" | [Three points](https://github.com/derekburnz/Clean-a-Cat/issues/4769#issuecomment-8159853036). Bad: turn `catPassPaid` off and tell the coordinator at once. Never roll live back past version 126 after the start: older builds wipe its progress |
| Jan 12, 1:20 PM | A week of the earlier 2x coins button and the smaller Starter Pack (5318), and the week after the sale (5147) | "Improve how the game sells" | [Owner's note](https://github.com/derekburnz/Clean-a-Cat/issues/5318#issuecomment-8225643029). One line per switch: keep, or off |
| No date: the next version read that says "a lot of play" | Frame rate on Android (4685) | "Watch live updates for problems", in its daily read | Good: "about as before". Bad: still worse with a lot of play |

## Switches to read back on in live
"Push merged fixes to live" writes the minute on the issue, "Sync-Agent" takes the line out.
- Versions 147 and 148: `sprayClears` (5404), with the second part of the fix in 148.
