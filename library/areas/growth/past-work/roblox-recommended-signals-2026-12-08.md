# The "8 official signals" reel, checked against Roblox (issue 2287, read 2026-12-08)

**Answer first.** All 8 signals in the reel match Roblox's own Discovery page. The reel's claim that money is not in the top group is also right. Two side claims are weaker: "90%+ of Roblox traffic" is reel only, and "only Home counts" is true for ads and off-platform plays, partly for search.

Source of the reel: oksitaine, Instagram reel posted Nov 14, 34.9K likes, 853K views, 163 s long, read signed in on Derek's desktop, view only. The reel counts down from 8 to 1; the countdown is the reel's order, not Roblox's rank. It shows a mock Home page, a game with "ads off", and a Roblox docs page at create.roblox.com/docs/discovery.

Roblox sources (OFFICIAL, read today): [Discovery page](https://create.roblox.com/docs/discovery) (page says last updated 2026-12-07), [Discovery FAQ](https://create.roblox.com/docs/discovery-faq) (no date shown), [Recommended For You algorithm Q and A](https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a) (Roblox video, June 18, 2026).

## The 8 signals in the reel's order
| # | Reel says | Roblox's own signal | Roblox tier | Verdict |
|---|---|---|---|---|
| 8 | Robux spent (example: 100 Robux per player) | Robux spent per user | Important | Confirmed by Roblox |
| 7 | Spend days (days with a buy) | Spend days per user | Important | Confirmed by Roblox |
| 6 | Real sessions | Qualified play sessions per user (filters out accidental clicks and quick bounces) | Important | Confirmed by Roblox. "Real sessions" is the reel's plain word for it |
| 5 | With friends? (join, invite, private server) | Intentional co-play days per user (days users return to play with friends through joins, invites or private servers) | Important | Confirmed by Roblox |
| 4 | How long do they play? (60 min a day shown) | Playtime per user | Most important | Confirmed. The 60 minutes is an example, Roblox gives no target |
| 3 | Do they come back? (28 day calendar) | Play days per user, split day 1, days 2 to 7, days 8 to 28 | Most important | Confirmed by Roblox |
| 2 | Do they stay? (under 1 min, 1 to 3 min, stayed) | First play bounce rate, a negative signal, with segments under 60 s and 61 to 180 s | Most important | Confirmed. "Stayed" is simply everyone not in those two groups |
| 1 | Do they click? | Play through rate: the share who play after seeing the tile in Recommended For You | Most important | Confirmed by Roblox |

Other claims in the reel:
- **Money is not in the top group:** confirmed. Roblox puts Robux spent and spend days in the second tier. The Q and A gives no weight for money. Roblox also says games strong in both retention and money "might receive broader distribution".
- **Only Home counts (ads, search and TikTok not counted):** partly. Roblox says engagement, retention and spend of players first acquired from ads are excluded, and that signals count only players who click from Recommended For You. The Q and A says plays from friends or off-platform sources do not count as the personalized test. Search is not named on the pages I read.
- **90%+ of Roblox traffic is Home:** reel only, not found on any Roblox page I read.
- Roblox adds: "no single signal determines ranking"; signals are per-user averages; the system tests a game daily and gives more impressions if it improves; new games are shown to a small group first; updates can earn a new look; signal window changed from 7 to 28 days; an older signal (QPDR) was dropped for too much weight.

## Against our playbook (library/areas/growth/playbooks/home-recommendations.md)
- It listed 7 signals and no qualified play sessions. Roblox lists 8; fixed.
- It said "retention matters most, then monetization" as one line. Roblox's tiers are now stated plainly; fixed. The old ordering of "quit under 1 min" and "1 to 3 min" as two signals is really one signal (first play bounce) with two segments; fixed.
- Nothing in it was disproved otherwise. The ads rule and explore then expand rule match the pages.

## What it means for Clean a Cat
We have no live player numbers yet (live still unreleased), so every line below is a plan, not a read.

| Signal | Applies? | What we do today | One change that would help |
|---|---|---|---|
| Play through rate | Yes, gates everything | 4 gate-passed Home thumbnails, free thumbnail test planned (issue 2271) | Tick all 4 Active at launch and keep one spare ready |
| First play bounce | Yes | First-minute switches (calmStart, washShowHow, hintOnCat) | Track load time and seconds to the first wash by device, and read the under 60 s and 61 to 180 s shares from Creator Hub |
| Play days (day 1, 2 to 7, 8 to 28) | Yes | returnGift (free crate on the next day's join), check-in gifts, daily quests | Read day 1 first; note each switch-on minute beside it |
| Playtime | Yes | jarFill, quests, goals | Judge by session length from our own first-session curve; no change before data |
| Co-play days | Yes, and cheap for us | inviteChip, friendBonus, friendWash, visiting, all behind switches | Put the friend switches in the launch order (issue 2293) and set private servers |
| Qualified sessions | Yes | nothing special | Keep load short; no accidental taps in the first screen |
| Spend days, Robux spent | Lowest priority | Crates with odds shown, passes | Nothing before retention data; no offers in the first minutes |

Not for us: copying the reel's idea that money is "ignored". Spend still counts in the second tier, and our odds and no dark patterns rules stay as they are.

Issues filed from this note: 2292 (our read sheet) and 2293 (friend switch order).

## Check list for next read
Re-read the Discovery page before any big decision: Roblox changed the signal list during 2026 (Q and A, June).
