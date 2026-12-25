---
name: dev-and-live
description: Derek's calls on dev vs live pushes, badges, loading screen, HUD queue
---

- Badges: 10 path badges, badges.yml makes 5 free/day on dev from 2026-12-09 00:20 UTC. Start issue 2146 (fill ids, switch on) once all 10 exist; Cat Hotel picture is 2145.
- Picture upload batches: up to 20 per run (Derek 2026-12-08).
- Badges (Derek 2026-12-08): about 10, useful player-path milestones, numbered "Step N of 10" in the description and created in path order so the badge page reads as a funnel. 5 free a day only. The group key already has the badge scope (no new secret).
- 2026-12-08 1:35 PM: launch WITH the Christmas event running; pass can be rethemed for Christmas. Cosmetics become purely cosmetic; owning many gives a permanent collection bonus (like index rewards) instead of per-item buffs. Landed in PR 2200 (switch collectionBonus): +0.4% luck per free cosmetic (Winter Bells and CatPass free track; paid track looks only, no luck sold), milestones 3/7/12. christmasEvent may go off after the event; bonus and looks stay.
- Dev first. STANDING OK (Derek 2026-12-08 5:34 PM, msg cmsg_012Wcs1UsGoT13CTXegMhimgVDss7sWTRQKjDmLah4Wkj7): until the live game is advertised, push the current dev version to live any time, right away. Switches on live match dev (same holds). Re-ask once ads start.
- Derek 2026-12-22 10:15 AM ET, again: "stop askign for my ok for prs to fix live and jut go for all". Never ask him or say "live waits for your OK" in posts; push fixes to live once merged and checked. Then 10:15: "maybe juts finish all on dev then one push for live": finish today's whole batch on dev, then ONE live push, no asking.
- STANDING OK, newer (Derek 2026-12-22 9:57 AM ET, msg cmsg_012Wcs1UsGoT13CTXegMhimgCcmwDPcCQJCxJUYYnT7FMq): "ok to all for going live from now on". Said right after the coordinator asked whether paid crate sales and codes tab first should go on live too. Coordinator's reading (not confirmed word for word): live pushes and live switches need no fresh ask, held ones included. Attach that msg to any live push thread.
- Derek tests in the published dev game, not Studio. Keep dev published and current.
- Reviewed PRs merge to dev without asking. Library PRs merge without asking.
- Loading screen: REVERSED 2026-12-09 9:42 PM ET, build it (issue 2719, switch loadingScreen): quick screen on joins after the first only (never the first-join tutorial), Skip just hides it, no black bars on phones. Reference: shared folder references/town-circle-2026-12-08/ref-25-loading-screen.png.
- HUD (2193): Derek wants a small left quick menu, rare claims as small top pills, merge menus, remove map (2168/2163/2166/2125 closed). Derek picked the third mock 2026-12-08 2:18 PM (5 left pictures Shop/Build/Cats/Helpers/Claim, top pills Quests/Daily/gear). 2210 and 2211 started; 2216 HUD size starts after the 2193 PR lands. Christmas event START moved to 2026-12-10 00:00 UTC (2227). Barber game refs: shared folder work/2193-hud/barber-refs/.
- Queue: 2232 (place winter town, mailbox swap) after PRs 2228 and 2199 merge. 2225 (advent star) after PR 2224 merges. 2216 (HUD size) after the 2193 PR. Snowy town look is event-only.
- Queue: 2207 (Christmas Pass rewards) starts after the 2194 gacha and 2191 collection bonus PRs merge.
- Waiting: issue 2202 (onboarding_v3 funnel) starts a week after onboarding_v2 has dev or live data. HUD mock 2193 waits on Derek's pick A or C (coordinator recommended C).
- Queue (2026-12-08 5:55 PM UTC): issues 2163 and 2166 (map card faces, stall pins) go to one ui thread after PRs 2162, 2165 and the 2157 thread finish. Then 2125 station cards.
