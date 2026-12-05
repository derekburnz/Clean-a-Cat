# What the growth videos mean for Clean a Cat (Growth-Agent, 2026-12-05)

Derek asked (2026-12-05) to go through every YouTube link and transcript Growth has and keep what is useful. Sources: the 12 videos read on 2026-12-04 (`video-notes-2026-12-04.md`), the rasdev video and three reels (`video-notes-2026-11-24.md`). Seven more videos are being read on the PC by Sync-Agent (YouTube blocks transcripts from the cloud); their notes get added below when they arrive.

Each claim is marked **Roblox** (checked against Roblox's own Discovery FAQ, https://create.roblox.com/docs/discovery-faq, read 2026-12-05) or **creator** (one or more YouTubers say so; not checked).

## Checked against Roblox
- **Ad players don't count for Home.** Roblox: "Engagement, retention, and monetization from users acquired through ads are excluded" from the ranking signals, and ads don't push a game down either. So ads are for learning and for a first push only.
- **What Home ranks on.** Roblox: play-through rate (clicks to plays), first-play bounce rate, play days per user and playtime per user matter most. Co-play days (playing with friends on purpose), sessions, spend days and Robux per user also count. All are averages per player, so 100 players who love the game beat 10,000 who leave.
- **Time windows.** Roblox: day 1, days 2 to 7 and days 8 to 28, on a moving window. A new game can be recommended before 28 days. The creators' "7 days became 28" matches this.
- **Updates change the signals.** Roblox says updates and gameplay changes move them. It does not say an update "resets visibility" (creator claim).
- **Wrong page text hurts.** Roblox: inaccurate name, icon or description causes bounces. Thumbnails nearly identical to other games can lower discovery.
- Not in Roblox's page: the "250 or 100 highly engaged players" threshold and the "60 minutes a day" playtime cap. Don't plan on either.

## The five takeaways that matter most
1. **The first minute decides everything** (all 12 videos agree; Roblox ranks first-play bounce). One clear goal, fun within 30 seconds, a reward within about 10 seconds, few pop-ups, phone-simple. Average sessions under 2 minutes is the red flag. A tutorial that was too hard cost one game 2 minutes of play and nobody noticed for 2 weeks (Zyonic). Our first-minute switches already go through Derek's dev run; the new step is a timed fresh-save phone run before launch (issue below).
2. **Ads test, Home grows** (Roblox plus 4 creators). A small launch budget spread over 7 to 10 days, goal Plays, used first to pick the best thumbnail. Ad players look worse than Home players (one creator's data: D1 9.4% vs 18.7%), so judge the game on Home players. A good click rate can't save a bad first minute.
3. **The thumbnail and page decide the click** (Roblox play-through rate plus 5 creators). Aim for 4 to 5% click rate or better; under 2 to 3%, make a new thumbnail rather than spend more. Winners show a clear face and the action at once, bright, with little text. A short page video that shows the core action in the first seconds also shows in the Home feed on phones. We have no page video yet.
4. **Friends together is an official signal** (Roblox co-play days). Issue 1776 (invite button and friend bonus) is the right next growth build after launch basics.
5. **Reasons to come back** (Roblox play days; 6 creators). A small update or event every 1 to 2 weeks after launch, a prompt for returning players only, daily rewards that grow, and always something to save up for. Our rules keep out streaks that reset, fake scarcity and making everything buyable. Events wait until after launch (Derek, 2026-12-01).

## Already covered (no new work)
- One clear player: a young kid who wants to wash and collect cute cats. Filter new features through that player (Tizzy's "rule of one").
- Proven loop with our own theme and twist (AlvinBlox, OddTown, Zyonic): that is Clean a Cat.
- Plain name that says the action (rasdev): we have it.
- Cheap first purchase where players already look (CuliRBLX): the Starter Pack. A second thing to buy already exists (passes, crates with odds).
- Pressure tricks seen in the videos (paid "skip the line", pulsing sun-ray offers, streak resets, "gone in 48 hours"): kept out by monetization-policy.

## New work filed (game repo)
- #1797 a timed 10 minute fresh-save run on a phone before launch (qa).
- #1798 store page video, muddy to sparkling in the first 3 seconds (store-art, needs-owner).
- #1799 launch ad and thumbnail test plan (Growth-Agent writes it; budget is Derek's).
- Launch thresholds are now in `benchmark-sheet.md`, written before any data.

## Decisions sent to Design-Agent for Derek's decisions page
1. Launch ad budget, #1799 (recommend about $100 total: 3 thumbnails at $10 a day for 3 days each, then the winner at $10 to $15 a day for 7 days, goal Plays, all devices).
2. A page video before launch, #1798 (recommend yes: 15 to 30 seconds, a muddy cat to sparkling in the first 3 seconds, made by Motion-FX from a dev recording).
3. Update rhythm after launch (recommend a small update every 2 weeks, first one about 10 days after launch, with a sneak peek on the street board).

## Seven videos still to read (Sync-Agent, PC)
T3QTXpFgKdo, E06DdHE6c4o, w2BWuAOmzRo, CRCcsYEB_6A, QMi8ud5zbDw, HFcegpPPvpI, i3RQXxZeVYc. Notes go in this file when the transcripts arrive.
