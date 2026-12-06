# Launch ad and thumbnail test plan (issue 1799, Growth-Agent, 2026-12-05)

Derek's call (decisions page, 2026-12-05): three test campaigns, each aimed at a different group of players with 2 to 5 thumbnails, then all the money on the best ads in one last campaign. Budget (Derek, 2026-12-05): "15-20$ per 3 day test campaign total and then the rest on winner campaign", so $15 to $20 for each 3 day test, about $45 to $60 for all three, and the rest on the winner. Nothing starts without his words, and Ads Manager is his account. Growth reads the numbers and never changes budgets, bids or campaigns.

## Roblox facts this plan rests on (read 2026-12-05)
- **Ad players don't count for Home.** Discovery FAQ: engagement, retention and spend from ad players are excluded from Home ranking. Ads pick the thumbnail and the audience. Home is earned by the first minute.
- **Home signals:** play-through rate, first-play bounce, play days and playtime per player, over day 1, days 2 to 7 and days 8 to 28.
- **Under-16 players can't play a new game yet.** Kids and Select page: a new game is shown only to age-checked players 16 and over until 100 unique plays by highly engaged, age-checked players within 60 days. Kids (5 to 8) and Select (9 to 15) see it only after that, and only with a Minimal or Mild rating (Moderate for Select). Derek's account also needs to be verified with 2-step verification, and either the refundable fee is paid or Plus or Premium has been active 2 months. Status: Creator Hub, the game, Publish Settings, Manage Audience. This matters most for us, because our players are young kids.
- **Ads Manager:** goals Plays, Earnings (limited) and **Qualify for Kids and Select** (reaches age-checked highly engaged players and stops once the game meets the threshold). Up to 10 thumbnails per campaign, shared evenly, with a per-thumbnail breakdown. Targeting covers location, age, gender, genre and device. Gender and genre reach only players eligible for personalised ads.

## Step 0: unlock young players (first, before any test)
- One campaign with the **Qualify for Kids and Select** goal and our best 2 to 3 thumbnails. It stops by itself once the game qualifies.
- Until then, every other test only reaches players 16 and over, who are not our audience, so its results say little about kids.
- Check Manage Audience daily; tell Derek the day the game qualifies.

## Step 1: three test campaigns (Derek's plan)
Run them side by side after Step 0: $15 to $20 each over 3 days (about $5 to $7 a day), goal Plays, automatic bidding.
| Campaign | Who | Thumbnails |
|---|---|---|
| A | genre: simulators and tycoons, all devices | 2 to 3 |
| B | genre: pets, roleplay and life games, all devices | 2 to 3 |
| C | no genre (broad), phones and tablets only | 2 to 3 |
The same thumbnails go in all three so the audience is the only difference.

**Small budget, small samples.** At $5 to $7 a day and 1 to 2 cents a play, each test brings roughly 750 to 2,000 plays and a few thousand to tens of thousands of views. Roblox splits a campaign evenly across its thumbnails, so 2 or 3 thumbnails per test (not 5) keep each one above about 300 plays, enough to see a 2% versus 5% click rate. With 4 or 5 thumbnails each gets too few to call. If a test ends with fewer than 300 plays per thumbnail, say it is too few and keep the best two for the last campaign rather than one. Write the thresholds before the start: keep a thumbnail at 4% click rate or better and about 1 to 2 cents a play; drop it under 2%. A campaign wins on minutes played and next-day return of its players, not on cheap clicks alone.

## Step 2: the last campaign
- The best 1 to 3 thumbnails, aimed at the best group, with the rest of the money, spread over at least 7 days (Roblox reads 28 days).
- The winning thumbnail also becomes the main Home thumbnail.

## How to read it
- Judge the game on Home players, not ad players. Expect totals to look worse while ads run.
- Read by device and give the player count with every number. Under 100 players per group is too few to call.
- Each day: click rate and cost per play per thumbnail and campaign (Ads Manager); sessions, bounce and D1 for Home players (Creator Hub). Log each start and stop minute in the benchmark sheet.
- Stop line: if after 7 days Home players still show a red flag on session length or bounce (library `Growth-Agent/benchmark-sheet.md`), stop ads and fix the first minute.
- Stop ads once Home brings players on its own.

## Before the first ad
- The game is live and the go-live checklist is done.
- The 10 minute fresh-save phone run (#1797) found no red flag.
- Derek has given the total budget.

## Money words
Never "free" in ads or store text, no countdowns, no promise the first minutes don't show. Ad spend and our own sales numbers stay out of the repo.
