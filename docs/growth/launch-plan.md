# Launch ad and thumbnail test plan (issue 1799, Growth-Agent, 2026-12-05)

Nothing here starts without Derek's own words: the budget is his (decisions page), and Ads Manager is his account. Growth reads the numbers; it never changes budgets, bids or campaigns.

## Why ads at all
Roblox's Discovery FAQ (read 2026-12-05): players who arrive from ads are left out of Home ranking, and ads don't push a game down either. Home ranks on play-through rate, first-play bounce, play days and playtime per player, over day 1, days 2 to 7 and days 8 to 28. So ads do two jobs: pick the thumbnail that gets clicks, and give Roblox early players to measure. They can't make Home like a game with a weak first minute.

## Before the first ad
- The game is live and the go-live checklist is done (`go-live-checklist.md`).
- The 10 minute fresh-save phone run (#1797) found no red flag.
- Thresholds are written (library `Growth-Agent/benchmark-sheet.md`, "Launch thresholds"), and the start minute goes in its log.

## Step 1: thumbnail test (about 9 days, about $90)
- Three of the four Home thumbnails in `store-page-uploads/3-homepage-thumbnails`, one campaign each, about $10 a day for 3 days.
- Goal: Plays. All devices, all countries, broad audience, automatic bidding.
- Keep a thumbnail at 4% click rate or better and about 1 to 2 cents a play. Drop it under 2%. Between 2 and 4%, keep it only if nothing beats it.
- If none reaches 3%, stop and make a new thumbnail (one clear face, the cat and the action, bright, little text) instead of spending more.

## Step 2: the winner (7 days, $70 to $105)
- The winning thumbnail becomes the main Home thumbnail, at $10 to $15 a day for 7 days, same settings.
- Spread the spend over the week rather than 2 days, since Roblox reads the first 28 days.

## How to read it
- Judge the game on Home players, not ad players. One creator's numbers: ad players returned the next day at half the rate of Home players. Expect the totals to look worse while ads run.
- Read by device and give the player count with every number.
- After each day: click rate and cost per play per thumbnail (Ads Manager), then sessions, bounce and D1 for Home players (Creator Hub, acquisition source Home).
- Stop line: after 7 days, if Home players still show a red flag on session length or bounce, stop ads and fix the first minute.
- Stop ads once Home brings players on its own (creators stop around 40 to 50 players online at once without ads).

## Money words
Never "free" in ads or store text, no countdowns, no promise the first minutes don't show. Ad spend and our own sales numbers stay out of the repo.
