# What Clean a Cat can take from Catch a Cat Cafe

Review-QA-Agent, 2026-11-30, for Derek's ask: "Go through the cat cafe repo/cat cafe library repo in depth and see if there are other mechanics / good ideas we should copy".

**Read:**
- derekburnz/Cat-Cafe at the default branch: 222 shared modules, about 330 services, controllers and screens, 1,462 Luau files, the tools and workflows.
- derekburnz/Cat-cafe-library: Growth's reads and A/B wrap-up, Design's game audit of 2026-11-19, the benchmark sheet and the project memory.
- Compared against Clean-a-Cat main eee9409.

**Skipped:** the customer code, which Model-Agent already mined (Roblox-Asset-Library PR 3, issue 1390). Ideas Clean-a-Cat already has are also left out: check-in card, quests, tip jar, away notifications, restart countdown, receipts held once, starter pack, crates with odds, recap card and like/favourite asks.

The game stays its own: these are systems and lessons, not Cat Cafe's look, names or loop.

## First, the lessons Cat Cafe paid for (no code, but they matter most)

1. **Getting to the core action in seconds was the biggest win it ever had.** The "new start" of Nov 20 (no intro, catch first, Rank Up in one tap) took first catch from 56% to 78%, Tier 2 from 46% to 60%, Park catch from 24% to 37% and Tier 3 from 11% to 26% (Growth, Nov 22). Clean a Cat's box to first wash in about 12 seconds is already on the right side of this. Keep it there and never put a step in front of it.
2. **Players skip camera-taking scenes.** Skip rates were 79% for the first bait cutscene and the companion unlock scene, 66 to 67% for station scenes, and 37% for the intro (42% on phones). Every moment that takes the camera should be short and skippable, or a small pop-up instead.
3. **Too many changes at once meant nothing could be read.** About 170 switches, dozens flipped in two days and prices changed three times in three days, so no read could say what worked. Design's fix was a holdout (1 new player in 10 frozen for a week) and split tests for the big bets. Cat Cafe has the code for both (IntroSplit, ReturnAB, Holdout, LoadingTest).
4. **Touch first.** 86% of its players were on touch, and phones lost the first Park catch three times as often as PC. Any timing-based step in Clean a Cat should be judged on a phone first.
5. **"Claim a thing" hooks did not lift D1.** D1 stayed at about 3% with a daily treat, a tomorrow board and away money. Design's read was that the hook has to be something the player started. Clean a Cat's long builds are exactly that, so they are worth protecting.
6. **No new systems until the first ten minutes work.** Cat Cafe had 105 server systems and 104 screens, and 9 in 10 players never saw past the second area.

## Ranked list

Effort: S is a day or less, M is two to four days, L is a week or more. "Where" is the path in derekburnz/Cat-Cafe under `games/cat-cafe/`.

| # | Idea | Why it helps Clean a Cat | Effort | Where in Cat Cafe | Lane |
|---|---|---|---|---|---|
| 1 | **Christmas advent calendar.** 24 doors, one tap each in order, a fixed prize shown before it opens, special cats on doors 6, 12, 18 and 24. Missed doors open late at two a day, so nobody is punished. The server clock and a switch lock the dates, and nothing is for Robux. | Christmas is the first big traffic moment, and the GDD already names it as the first event. It gives a daily reason to return through December, it is fully free, and it needs no new loop. Cat Cafe's code is pure and has specs. | M | `src/shared/Advent.luau`, `server/Services/AdventService.luau`, `client/Effects/AdventFx.luau`, Design's advent-calendar-spec.md | Design (prizes), Gameplay |
| 2 | **Server memory cleanup.** Destroy a replaced character and a departed Player object a short time after they leave. Also turn on Workspace.PlayerCharacterDestroyBehavior in Studio. | Cat Cafe measured server memory growing about 97% over a server's life. A connection to an old character keeps it alive for the whole server. That is cheap to fix and costly to find later. | S | `src/shared/LeaveCleanup.luau` and its server use | Gameplay; Sync for the Studio setting |
| 3 | **Smoke test on every publish.** Open Cloud Luau Execution runs a script in a real Roblox server against the saved place version. It requires every module and builds the world, and fails the publish on any error. | It catches the errors our cloud checks can't see: a missing instance, a bad require or a top-level runtime error. Today those reach dev and are found only by Sync. | S | `tools/opencloud/run-luau.sh`, `tools/opencloud/Smoke.luau`, the step in `.github/workflows/publish.yml` | Tools (Gameplay) |
| 4 | **Owner test mode.** A short list of owner user ids, decided by the server only, can buy passes and products in the real game without spending Robux. It goes through the normal grant path, writes no receipt, shows a "TEST" label, and the bought items are untradeable. | It unblocks #1236: purchases can't be tested in a local place, and test purchases on dev need a person in Studio. It also lets Derek check every product on dev before live. | M | `src/shared/OwnerTest.luau`, `server/Services/OwnerTestService.luau` | Gameplay (monetization-policy review) |
| 5 | **Split tests and a holdout.** Assign a player by user id, keep the assignment in the save or a player attribute, and write a funnel field so each half reads separately. Add a skip event on every scene that can be skipped. | This is lesson 3. Clean a Cat already has many first-session switches. Without a split, reading a D1 change after launch will be a guess. | M | `src/shared/IntroSplit.luau`, `ReturnAB.luau`, `Holdout.luau`, `StartFunnel.luau`, `FirstFive.luau` | Growth (plan), Gameplay |
| 6 | **Scheduled live events.** A workflow writes a list of events to a DataStore. Every server polls it and the shared clock starts and ends each event together, with no publish. Effects include 2x coins, more special visitors, a rare cat shower and a free cosmetic. Admin events can be fired from the workflow. | It gives the weekend and update-day pulls that Roblox's Events cards point at, and it's safer than a publish, because nothing changes in code. | L | `src/shared/CafeEvents.luau` (1,161 lines), `EventService`, `tools/opencloud/events.sh`, `.github/workflows/events.yml`, `AdminWheel.luau`, `CatStorm.luau` | Design (events), Gameplay, Growth |
| 7 | **Codes box.** Codes are not case sensitive, and the box locks after a few wrong codes in a short window. Each code pays once per account. | A cheap way to reward group members and social followers, and a standard Roblox habit players look for. | S to M | `src/shared/Codes.luau`, `CodeEntry`, the code box UI | Gameplay, Growth (codes) |
| 8 | **Rare wash shout-out across servers.** A chat line such as "Global: Sam washed a Legendary ..." goes to every server through MessagingService, rate-limited to one line per 5 s per server. | Social proof that rare cats exist and are washable, at no cost to the player. It fits the "find out which coat was hiding" hook. | S | `src/shared/GlobalCatch.luau`, `GlobalCatchService`, `RareCatchChatController` | Gameplay |
| 9 | **Invite reward.** A new player who joins through an invite is linked to the inviter once. Both get an earned-only reward after the joiner plays a few minutes, with a daily cap. The invite card shows once, between minutes 5 and 15. | A friend in the server is already worth 10% in Clean a Cat, so this rewards bringing one. It must never pay for just sending an invite. | M | `src/shared/Invites.luau`, `PalJoin.luau` | Gameplay, Design |
| 10 | **Paid prizes paid in steps.** Each step of a multi-part grant runs in its own pcall. The riskiest step runs first and, if it fails, the whole receipt is undone. A later fault loses only its own step, and that is logged. | Clean a Cat's PurchaseService wraps the whole grant in one pcall and records the receipt only if it all succeeds. A pack that throws after paying its first part (say the coins) is answered NotProcessedYet, and the redelivery pays that part again. Worth checking each grant's order against Cat Cafe's #2127 finding. | S | `src/shared/Grant.luau`, `docs/growth/purchase-edge-cases-2026-11-07.md` | Gameplay (Review-QA checks) |
| 11 | **In-game bug report box.** A short form saves to a DataStore with the device and place version, and a workflow prints the day's reports. | Players and friends report what testers miss, and nobody needs Studio to read the reports. | S to M | `src/shared/BugReport.luau`, `BugReportService`, `tools/opencloud/bug-reports.sh` | Gameplay, QA |
| 12 | **Update gift on update day.** Each update carries one small gift id that pays once per account on the next join, with a banner. It needs no new save field. | It rewards coming back after an update and gives the update post something to say. Lower than the items above, because lesson 5 says claim hooks alone don't lift D1. | S | `src/shared/UpdateGift.luau`, `ReturnGift.luau` | Gameplay |
| 13 | **Phone performance watch.** Log frame time and client memory by device and suggest the low quality mode once on a slow device. | Phones were at about 49 FPS against 86 on PC, and phone players left earlier. | M | `src/shared/PerfWatch.luau`, `MemoryWatch.luau`, `PerfSuggest.luau` | Gameplay, Growth |
| 14 | **Money pop-ups batched, and short numbers.** One float at most every few seconds carries everything paid since the last one, written as "+16K". | It keeps the screen calm once helpers earn often. It isn't needed yet at today's coin sizes. | S | `src/shared/PayBatch.luau`, `ShortNumber.luau` | UI |
| 15 | **Pity timer for the rarest.** Each rarity has a clock after the last one, so a long dry spell always ends. Shared across servers through MemoryStore. | This only applies if special visitors or crates feel too rare in playtests. With crates it must stay inside rule 9 (odds shown). | M | `src/shared/Pity.luau` | Design |

**Looked at and left out:**
- Area streaming (AreaOnly, AreaWhole, LiteCut) and catch timing (Circles, TouchReach, FreeCatch): Clean a Cat has one spa and no net.
- Trading: a young audience, a moderation load, and no need yet.
- The Cafe Pass and the second currency (Golden Fish): lesson 6, too many systems.
- Leaderboards: fine later, but Design's audit put new systems behind the first ten minutes.

## Filed as issues

- #1394: Christmas advent calendar (design, gameplay)
- #1395: server memory cleanup (gameplay)
- #1396: smoke test on every publish (tools)
- #1397: owner test mode (tools, qa)
- #1398: split tests, holdout and skip events (design, gameplay)
- #1399: scheduled live events (design, gameplay)

Ideas 7 to 15 are in this file only. File one when its lane has room.
