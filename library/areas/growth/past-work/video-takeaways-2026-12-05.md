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
1. Launch ad budget, #1799 (recommend a small total: each of 3 thumbnails for 3 days, then the winner for 7 days, goal Plays, all devices). The amounts are not written here: ad money numbers stay out of this repo (rule 13) and are in the private notes.
2. A page video before launch, #1798 (recommend yes: 15 to 30 seconds, a muddy cat to sparkling in the first 3 seconds, made by Motion-FX from a dev recording).
3. Update rhythm after launch (recommend a small update every 2 weeks, first one about 10 days after launch, with a sneak peek on the street board).

## Second batch: 7 YouTube videos and Derek's 4 reels (read 2026-12-06)
Raw text: kept on the PC, never committed; later notes are in `../transcripts/` beside this file (Sync-Agent, PC, signed out). The reels have caption, on-screen text and comments only; Instagram gives no spoken words when signed out.

### New and checked against Roblox
- **Roblox tests Home thumbnails for free.** Thumbnails page: with 2 to 5 thumbnails ticked Active, Roblox shows each to random players, then sends more views to the best one per player group, and shows results in a Thumbnail Performance table. Its tests: +8.5% qualified play-through on average, some +50%. Use 16:9 at 1920 by 1080, under 3 MB, nothing important at the bottom (the player count covers it). **We have 4 gate-passed Home thumbnails, so tick all 4 Active at launch.** This makes the paid ads a test of audiences more than of thumbnails (Arkash, checked).
- **Share links pay.** Creator Rewards page: a new or returning player (away 60 days) who joins through our share link and plays 10 minutes earns us 35% of their first $100 of Robux spend in 60 days, once the game averages 100+ daily players and the account is ID-verified. Also 5 Robux a day for each Active Spender who plays us 10+ minutes as one of their first three games. So every outside post (TikTok, Shorts, group) should use a share link, never the plain game link.
- **Page videos** (thumbnails page): real gameplay only, no spoken audio, no ad words, 3 uploads a month and a rejection still counts. Details on issue 1798.

### New, creator claims (not checked)
- **Benchmarks (Arkash, citing GameAnalytics on 500+ games):** D1 about 10% median and 22% for top games; D7 1.6% median and 9% top; session about 10 minutes median and 21 top; only about 3.8% of players pay. Our thresholds in `benchmark-sheet.md` are adjusted to these.
- **Fix a stat with a hypothesis (Tizzy, "Stats FAST"):** low playtime means the core action isn't satisfying (every action needs a sound or effect); low D1 usually means the tutorial (track each step in a funnel, show don't tell); low payer rate: a cheap starter pack plus one repeatable small offer at a natural moment (his: "double your offline earnings for 19 Robux" on collect); revenue per payer: a small, medium and large pack. Method: look at player words (Roblox's Audience feedback page, reports, watching live), the numbers (the new-user first-session curve under Analytics, Engagement, then play to the minute where it drops) and the top rival, then ship one change and keep it only if the stat moves. Our live switches fit this exactly: ship behind a switch, read, keep or turn off.
- **Pick up and play (Tim Ruswick):** simple controls first, depth later. Matches our first-minute work.
- **Game design building blocks (Tizzy, "Like You're 5"):** fantasy (the main verb), one unique mechanic, core loop, where the luck happens, level design, tension (a moment of "just made it"), progression and collection. Take a reference game and change about 20% where it matters, mostly fantasy and the unique mechanic. The fantasy also picks the audience ("save animals" draws a different crowd than "steal a thing"). For Design: our tension moment is the open question (sent as a question).
- **Audience and money (BruceDevs):** games played mostly by young kids earn far less per player, so price low and keep the payer rate up. Check our age and country mix in Creator Hub after launch before changing prices. A community (Discord) lifts D1 and D7; for our young players a Roblox group is the safe version.
- **Promote for free (deveLOL):** themes players already search for; AI-looking thumbnails get thumbs down.
- **Roadmap (Arkash):** test with up to 10 age-checked friends before publishing; a fixed update rhythm with a countdown in game to the next update; the Moments tab for clips; join from a browser link coming late 2026.
- **BlockHakk:** mostly generic plus a course ad; nothing new.
- **Reels:** oksitaine's thumbnail case (2% to 4.7%): one clear promise, a hero and a surprise, three thumbnails tested with small ads for a couple of hours. oksitaine's "8 signals" reel retells Roblox's discovery page (checked in roblox-recommended-signals-2026-12-08.md: all 8 confirmed). soysaucedev: a polish checklist (rounded shapes, clear hint banners, effects on every action) wrapped in an ad for paid reviews. oogwaybusiness (Derek's "video scripts"): not about Roblox; its script shape is what to copy for our own reels: a result in the first 3 seconds, word-by-word big captions mid screen so it works muted, a cut every 1 to 2 seconds, one ask at the end (ours: a question for kids, never a link-bait comment ask).

### Done from this batch
- Launch plan (issue 1799) gets the free thumbnail test, share links and Derek's budget.
- Benchmark thresholds adjusted to the GameAnalytics medians.
- Questions sent to Design-Agent for the decisions page: a repeatable small offer on away coins, an in-game "next update" sign, and our tension moment.
- Player-words sources (Audience feedback page, watching live) added to issue 1803.
