# Playbook: Roblox Home recommendations

Home (the "Recommended For You" rows) is how a Roblox game grows without paying for every player. This is what moves it and how to work on it. Sources are named at the end. Roblox changes this system, so re-read the official pages before a big decision.

## How it works
- **Two stages.** Retrieval picks a set of games a player might like. Ranking orders them. Ranking depends on how players who arrived from Home behave.
- **Explore, then expand.** A new game is shown to a small group first. If that group plays, stays and comes back, it is shown to similar groups. A content update is one known trigger for a fresh look. There is no published recovery time and no permanent ban.
- **Signals are per-player averages,** not totals. A small game with strong numbers can outrank a big one with weak numbers.
- **Ads do not count.** Players first acquired from ads are left out of ranking. Ads can help a game get considered in retrieval, and they are a way to buy test players for your funnels. Nothing more.

## The signals, in the order to fix them
Roblox's Discovery page (updated 2026-12-07) puts them in two tiers and says no single signal decides. Checked in `../past-work/roblox-recommended-signals-2026-12-08.md`.

**Most important:**
1. **Play through rate:** of the people shown the tile, how many press play. Moved by the icon, the thumbnails and the title. This gates everything.
2. **First play bounce rate** (a negative signal): the share who leave after a short first play, split into under 60 seconds and 61 to 180 seconds. Moved by load time, the first 20 seconds and whether the game is what the tile promised.
3. **Play days per user:** coming back, split day 1, days 2 to 7 and days 8 to 28.
4. **Playtime per user,** in the same three splits. Roblox caps it at 60 minutes per user, per game, per day (Discovery page, read 2026-12-09, issue 2500), so short daily visits help ranking and long grind sessions add nothing past the cap. The play days splits (day 1, days 2 to 7, days 8 to 28) cover 28 days, so the video claim of about 4 weeks is right.

**Important (second tier):**
5. **Intentional co-play days:** days players return to play with friends by join, invite or private server.
6. **Qualified play sessions:** real sessions that filter out accidental clicks and quick bounces.
7. **Spend days per user.**
8. **Robux spent per user.**

Money is in the second tier. Roblox's own advice: start with your weakest signal; strong retention and strong monetization together may earn broader distribution, but both matter only if players press play and stay.

## Where to read them
Creator Hub > Analytics > Acquisition > the Home recommendations tab. Each number has a benchmark against similar games. Read these two benchmarks: your genre and "experiences with similar players". Acquisition data lags about two days.

## The promise rule (no clickbait)
The tile is a promise about the first minute. A tile that wins the tap and loses the player in the first minute now hurts the game twice. Before any icon, thumbnail, title or first description line:
1. List what a new player really sees and does in their first three minutes.
2. Keep only promises on that list. Lead with the real core action.
3. No rare or late-game hero art unless a new player really sees it early.
4. No invented numbers, odds or money amounts on a picture.

## Icon and thumbnails
- One clear subject with a readable face or action. Show the feeling and the one mechanic that makes the game different.
- Check at phone size: about 150 px wide for a thumbnail and about 50 px for the icon. If it does not read, make the subject bigger.
- qptr.io (free, no login) drops a thumbnail into a mock Roblox Home, Search or Charts page between real games, on desktop, phone and console. Upload the picture, type the game's name and look at the phone view. In the first game's check, small words on the thumbnail could not be read on a phone and lighter pictures looked washed out next to the bright, high-contrast neighbours: one big subject, one or two big words at most, strong colour.
- Three words at most on a picture, huge and high contrast. A picture named after a feature does worse than one that shows an action.
- Never crop the main character. Do not copy another game's layout.
- Home thumbnails can be tested: upload a set and Roblox rotates them. Give each about 1,000 impressions before judging, then replace the worst. One new thumbnail every 4 to 5 days at most; tap rate decays, so keep one spare ready.
- Upload order: detail page pictures first, then the Home set, then the icon last (it changes the tile everywhere). Log the upload minute so the read starts from it.
- The store page video matters: real gameplay, the best moment in the first 3 seconds.
- Every upload waits for the owner's OK on a contact sheet. Moderation can take minutes to hours.

## The first minute
- A new player does the fun thing the name promises inside 20 seconds.
- No social asks, shop prompts or like requests in the first minutes.
- Fewer pop-ups. One instruction at a time.
- Measure load time by device. Players leave while loading.
- Read when they leave before fixing: a drop inside 60 seconds is usually speed (load, memory, cheap phones); a few minutes in is onboarding; a fine first session with a weak day 1 is the core loop (Masty, 2026-12-20 notes).
- Make the first time louder: the first scrub clears more dirt than usual, so the loop clicks at once. A goal bar after the tutorial starts part filled, never at zero.
- Every hint works on mute and without reading: a picture, motion or the world shows it, never a sound or a paragraph alone.
- Before a first session change, play a fresh save on a cheap phone with the sound off and note every "now what?" second. Read the onboarding funnel by device; console players can fail where others pass.

## Working rhythm
Fix the worst signal, ship it, wait for the data window, read, repeat. More ads without a better game does nothing. Judge a first-session fix only after a clean week on a steady audience.

## A good sign and a bad sign
- Good: Home shows the game to more people each day for several days and the tap rate holds near the benchmark.
- Bad: impressions fall day after day. That means the group Roblox tried did not respond. It is a failed test, not a ban. The fix is a better tile and first minute, then a trigger such as a real content update.

## Featured programs
Being featured brings a wider, less targeted audience, so per-player numbers drop at once. Plan for it; it is still worth having.

## Sources
- Roblox Creator Docs: the Discovery page, the Ads Manager page and the Kids and Select page (create.roblox.com/docs). Official.
- Roblox's developer conference talk on what drives discovery. Official.
- Creator videos on thumbnails and the algorithm. Opinion; use for ideas, verify against the official pages and your own numbers.
