# Launch ad and thumbnail test plan (issue 1799, Growth-Agent, 2026-12-05)

Derek's call (decisions page, 2026-12-05): three test campaigns, each aimed at a different group of players with 2 to 5 thumbnails, then all the money on the best ads in one last campaign. Derek set a small fixed amount for each 3 day test and the rest on the winner (2026-12-05). The amounts are kept private in the shared project folder (`Growth-Agent/launch-budget-2026-12-05.md`), not in this public repo. Nothing starts without his words, and Ads Manager is his account. Growth reads the numbers and never changes budgets, bids or campaigns.

## Roblox facts this plan rests on (read 2026-12-05)
- **Ad players don't count for Home.** Discovery FAQ: engagement, retention and spend from ad players are excluded from Home ranking. Ads pick the thumbnail and the audience. Home is earned by the first minute.
- **Home signals:** play-through rate, first-play bounce, play days and playtime per player, over day 1, days 2 to 7 and days 8 to 28.
- **Under-16 players can't play a new game yet.** Kids and Select page: a new game is shown only to age-checked players 16 and over until 100 unique plays by highly engaged, age-checked players within 60 days. Kids (5 to 8) and Select (9 to 15) see it only after that, and only with a Minimal or Mild rating (Moderate for Select). Derek's account also needs to be verified with 2-step verification, and either the refundable fee is paid or Plus or Premium has been active 2 months. Status: Creator Hub, the game, Publish Settings, Manage Audience. This matters most for us, because our players are young kids.
- **Ads Manager:** goals Plays, Earnings (limited) and **Qualify for Kids and Select** (reaches age-checked highly engaged players and stops once the game meets the threshold). Up to 10 thumbnails per campaign, shared evenly, with a per-thumbnail breakdown. Targeting covers location, age, gender, genre and device. Gender and genre reach only players eligible for personalised ads.

## Free from day one: Roblox's own thumbnail test
Roblox's thumbnails page (read 2026-12-06): with 2 to 5 Home thumbnails ticked **Active**, Roblox shows each to random players, then sends more views to the best one for each player group ("thumbnail personalization"). Results show in Creator Hub, Home Page tab, Thumbnail Performance, after a few hours. Roblox's own tests: +8.5% qualified play-through on average. Use 16:9, ideally 1920 by 1080, under 3 MB, with nothing important along the bottom, where the player count sits. **At launch, tick all four gate-passed Home thumbnails Active** (`store-page-uploads/3-homepage-thumbnails`). It costs nothing and runs alongside the ads.

## Share links for every outside post
Creator Rewards page (read 2026-12-06): a new player, or one back after 60 days away, who joins through our share link and plays 10 minutes earns the game 35% of their first $100 of Robux spending in 60 days, once the game averages 100 or more daily players and a group member who can configure group revenue (Derek) is ID-verified. Players who come by a direct link or by search also count (only one path is credited per player), so the share link matters mainly because it shows which post brought them. So every TikTok, Shorts, group or Discord post uses its own share link, never the plain game link. Derek makes the links (his account); results show under Analytics, Share Links.

## Short clips (Shorts, TikTok)
From vidIQ's "How to Escape EVERY YouTube Shorts View Jail" (notes in `library/areas/growth/transcripts/2026-12-06/`). Derek has a scheduling tool connected for posts, on a channel he will rebrand to Clean a Cat. Every post still needs his go-ahead.
- Make our own clips from real dev gameplay only. No reposts or mass-made AI clips, because they stall near zero views.
- Keep the channel to one idea: wash and dress up cute cats.
- Open with a reason a stranger cares in the first second, such as a very muddy cat, a rare cat or "can this cat get 5 stars?". Never open on a menu.
- Keep the picture moving the whole clip. End as soon as the payoff lands (the before and after, the 5/5 card, the reveal), with no outro and no "subscribe" ask.
- Test clips run 15 to 30 seconds. Check where viewers leave and cut the slow middles.
- If clips stall at the same count, change the hook or the format rather than posting more of the same. Judge clips by watch time, not views alone.
- Each clip links the game with its own share link (above).

## Step 0: unlock young players (first, before any test)
- One campaign with the **Qualify for Kids and Select** goal and our best 2 to 3 thumbnails. It stops by itself once the game qualifies.
- Until then, every other test only reaches players 16 and over, who are not our audience, so its results say little about kids.
- Check Manage Audience daily; tell Derek the day the game qualifies.

## Step 1: three test campaigns (Derek's plan)
Replaced on 2026-12-24 by `ad-test-2026-12-24.md` (issue 4338): the same settings in all three and different pictures, four new and the current ones in each. Step 0 above was dropped by Derek on 2026-12-20 (plain plays).
Run them side by side after Step 0: the same small amount each over 3 days, goal Plays, automatic bidding.
| Campaign | Who | Thumbnails |
|---|---|---|
| A | genre: simulators and tycoons, all devices | 2 to 3 |
| B | genre: pets, roleplay and life games, all devices | 2 to 3 |
| C | no genre (broad), phones and tablets only | 2 to 3 |
The same thumbnails go in all three so the audience is the only difference.

**Small budget, small samples.** At this size each test brings only a few hundred to a couple of thousand plays. Roblox splits a campaign evenly across its thumbnails, so 2 or 3 thumbnails per test (not 5) keep each one above about 300 plays, enough to see a 2% versus 5% click rate. With 4 or 5 thumbnails each gets too few to call. Roblox's free Home thumbnail test (below) does the fine thumbnail work, so the paid tests mainly compare audiences. If a test ends with fewer than 300 plays per thumbnail, say it is too few and keep the best two for the last campaign rather than one. Write the thresholds before the start: keep a thumbnail at 4% click rate or better and a low cost per play; drop it under 2%. A campaign wins on minutes played and next-day return of its players, not on cheap clicks alone.

## Step 2: the last campaign
- The best 1 to 3 thumbnails, aimed at the best group, with the rest of the money, spread over at least 7 days (Roblox reads 28 days).
- The winning thumbnail also becomes the main Home thumbnail.

## How to read it
- Judge the game on Home players, not ad players. Expect totals to look worse while ads run.
- Read by device and give the player count with every number. Under 100 players per group is too few to call.
- Each day, read the 8 Home signals in `library/areas/growth/benchmark-sheet.md` (section "Roblox's 8 Home signals"), two days after the day they cover, with the quit under 60 s and 61 to 180 s split by device, day 1 return and co-play days, and beside the day 1 read the switch-on minutes of that day. Also: click rate and cost per play per thumbnail and campaign (Ads Manager); sessions, bounce and D1 for Home players (Creator Hub). Log each start and stop minute in the benchmark sheet.
- Stop line: if after 7 days Home players still show a red flag on session length or bounce (`library/areas/growth/benchmark-sheet.md`), stop ads and fix the first minute.
- Stop ads once Home brings players on its own.

## Before the first ad
- The game is live and the go-live checklist is done.
- The 10 minute fresh-save phone run (#1797) found no red flag.
- Derek has given the total budget.

## Money words
Never "free" in ads or store text, no countdowns, no promise the first minutes don't show. Ad spend and our own sales numbers stay out of the repo.
