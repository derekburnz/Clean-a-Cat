# Main Quest in 10 steps (2026-12-27, design, status: agreed, not built)

Issue 4758. It also settles issue 4707 (one big unlock in the first 5 minutes). Built by issues 4759 (the list), 4760 (the card), 4761 (the final scene) and 4765 (the cheap Spa Level 2).

Derek, 2026-12-27: "keep the main quest less long (ideally around 10 steps with a progress bar and consistent sizing (so remove some text if needed pre step)) and more focused on teaching them the actual game instead of repetitive quests and if they manage to complete all 10 quests then can show them a final cutscene and be like "Create the best Spa!", and then rest of game is whatever they want to do self guided".

**Hook:** in ten quick quests you go from one tub to your own Cat Hotel.

## The ten quests

| # | id | Words on the card | Picture (Icons) | Done when | Go leads to | Pays (before) | Planned at |
|---|---|---|---|---|---|---|---|
| 1 | `wash1` | Wash 2 cats | `QuestWash` | 2 washed by hand, Suds is the first | the next cat | 25 (25) | 1:45 |
| 2 | `hireJo` | Hire Jo | `StaffJo` | Jo is hired | Helpers, Jo's Hire | 60 (25) | 2:05 |
| 3 | `shampooUse` | Use Bubble Shampoo | `SupplyShampoo` | Use is pressed on one | Supplies: its Buy, then its Use | 50 (50) | 2:35 |
| 4 | `secondTub` | Build a Second Tub | `ShopBuildSecondTub` | it stands | Build, its row | 30 (30) | 3:00 |
| 5 | `checkin` | Claim a Daily gift | `Calendar` | a day is claimed | Daily, today's Claim | 50 (20) | 3:15 to 4:10 |
| 6 | `crate1` | Open a crate | `Crate` | a pet is owned | the crate window | 50 (50) | 3:35 to 4:30 |
| 7 | `petJo` | Give Jo a pet | `QuestJoPet` | a pet is in a helper's slot | Pets, Jo's slot | 60 (40) | 4:00 to 5:00 |
| 8 | `visitStall` | Get a Market gift | `TownPinStall` | the free first item is taken | the Market stand | 100 (30) | 5:00 to 7:25 |
| 9 | `spaTier2` | Reach Spa Level 2 | `ShopBuildSpaTier2` | it is built | Build, its row | 200 (150) | **5:30 to 9:05** |
| 10 | `hotel` | Open the Cat Hotel | `Hotel` | it is built | Build, its row | 200 (200) | 8:30 to 10:55 |

- Quest 6 also pays a Cosmetic Crate with a wallpaper in it (issue 5200, switch `firstWalls`, `cosmetic-crate.md`). Its arrow goes before quest 7's, 2 minutes at most.
- The first time is a player who follows the card; the second is a slow player who also washes a cat before quests 5, 8, 9 and 10. Both are worked out, not timed on a phone.
- Every line is at most 4 words and 18 characters, so the card can be one size (issue 4760). A longer line is cut here, never shrunk.
- Only quest 1 asks for a wash. The kinds change each time (wash, hire, supply, build, claim, open, equip, walk, build) up to the last two, which are both builds on purpose: Derek's call of 2026-12-16 (issue 3368) is that the Cat Hotel is the first goal after Spa Level 2. One changes the front of the spa, the other opens a new room.
- Quests 9 and 10 also give one Cosmetic Crate each, once issue 4743 has built it. It changes no coin sum. It does not count for quest 6, which wants a pet.
- Everything that left the list stays in the game: play gifts, Bubble Soap, the Index, chairs, counter, the gift hunt, Jo's level, the Third and Fourth Tub, Sam, Spa Level 3.

**Why these.** The newest `goals_v3` read (health check run 52178515973, live, new players since version 123) loses many before hiring Jo, the play gift, buying shampoo and using it; with few players counted, also before the Market and the Cat Hotel.
- Play gift: out. It is a wait for a clock and teaches nothing the Daily gift does not.
- Shampoo: two quests become one with no wash in it. The first pack costs 10 coins and Use comes before the window closes (issue 4700).
- Jo, Market, Cat Hotel: kept, each is a part of the game. Jo has the dimmed Helpers button (`hireSpot`), the Market pays more, the hotel costs less.
- Builds in a row (soap, chairs, counter) and the late grind (20 washes, seats, counter, Level 3, Fourth Tub): out.

## The big unlock: Spa Level 2 at about 5:30 (issue 4707)
- **What the player sees:** the camera goes to the street and the whole front of their spa changes (`spaLevelScene`). It opens the Cat Hotel, the Third Tub and the other level 2 builds.
- **When:** 5:30 for a player who follows the card, up to about 9:00 for a slow one who washes in between. That is a little past the 5 minutes issue 4707 asks for: the Market has to come first, so that the hotel can follow the level. The coins allow it right after quest 7, so a player who opens Build sooner can have it at about 4:30.
- **What it costs:** 250 coins and only the Second Tub. Today: 2,500 coins, the Second Tub, the Wood Counter (600) and the Waiting Chairs (200), planned for minute 30 to 60.
- **The Cat Hotel:** 400 coins, today 1,500. Without this, quest 10 is about 30 washes in a row, the thing Derek asked to stop.
- **Why this one:** in Catch a Cat Cafe 62% of players on its no-tutorial start reach the first level up, which opens a new area, and it keeps more players at minute 10 (issue 4706). That the unlock is the cause is likely, not proven.
- **Switch:** `spaEarly`, off by default, for both prices and the shorter need. `questTen` goes on only where `spaEarly` is on; without it quest 9 is far out of reach.
- **Number to watch:** share still playing at 5 and 10 minutes in `playtime_v3`, a full day before and after, read by device.

## Coins at each quest
A new player holds at least 300 coins after the first customer (`openingBonus` tops them up to Jo's price).

| Quest | Coins before | Price | After, with its pay |
|---|---|---|---|
| 1 Wash 2 cats | 300 | | 325 |
| 2 Hire Jo | 325 | 300 | 85 |
| 3 Use Bubble Shampoo | 85 | 10 | 125 |
| 4 Build a Second Tub | 125 | 60 | 95 |
| 5, 6, 7 Daily, crate, pet | 95 | | 145, 195, 255 |
| 8 Get a Market gift | 255 | | 355 |
| 9 Reach Spa Level 2 | 355 | 250 | 305 |
| 10 Open the Cat Hotel | 305 | 400 | 95 short: about 3 washes at 37 coins, 6 at the old low measure of 16 |

- So from quest 2 to quest 9 a player is never short, even with no wash at all. Play gifts, Index rewards and Jo's own coins come on top and are not counted.
- 37 coins is the average customer on paper (`payBalance`, `rareSteps`, 2 stars, bow and tub bonus); 16 was measured on 2026-11-26, before those.
- The list pays 825 coins (the 25 quests of `goals_v3` pay 2,180, over about two days). No quest pays less than it did. The 30 coins for buying shampoo moved to Jo.
- What it takes out of the economy: 3,350 coins of prices for a new player. The counter and chairs are not lost, since Spa Level 3 still needs their second steps. Spa Level 3 (20,000), the tools (56,930 in all) and the Third Tub (1,000) carry the long game and keep their prices.
- The Cat Pass gives 10 paws a quest for at most 3 quests a day (`CatPassRules`), so a shorter list ends that extra sooner; washes and daily quests carry the pass.
- A save that already paid the old prices gets nothing back: it kept what it bought, and the price went down for everyone.

## After quest 10
- Quest 10 pays, then the scene of issue 4761 plays once: their spa, their cats, "Make the best spa!". With `finaleShow` (issue 5136, Derek 2026-12-29) it is a dream spa instead: a bare Level 1 spa goes up to Level 3 from the street, then the inside with a gold tub, three helpers, customers, cats and the Royal look. Only that player sees it and their own spa does not change. About 5 seconds; Skip fills up for 3 of them before it works. Its reward is one Royal Crate, so there is a spare pet to send on the first expedition from the new hotel.
- The server gives the crate with quest 10's pay, not with the scene, so a skip or a lost connection loses nothing.
- Then the card, Go and every quest arrow are gone for good (`goalEnd`). Daily and weekly quests stay in their window.
- Reward pop ups, such as "Main Quest: +1 Cosmetic Crate!", wait until the scene is over (issue 4990).
- The hotel's own one-time arrow over the expedition stand (issue 4719) waits until the scene is over.

## Old saves
The list is a new list with its own base, 30000, so `save.guide.at` alone says where a save is and no save field is added. The ten come in the same order as on the old list, so everything a save was paid for lies before the place it lands on.
1. A reward that waits on the old list is paid first. Then the save moves.
2. It lands on the first new quest it has neither passed on the old list nor already done. A save still on the old quest 1 keeps its count.
3. A later quest it did ahead of its turn was never paid, so it pays once when its turn comes, as today.
4. All ten passed or done: it lands past the end. No card, no scene, no crate.
5. The scene and its crate come only when quest 10 is **paid**, never when it is passed.

| On this old quest | Lands on |
|---|---|
| Wash 2 cats | 1 |
| Hire Jo | 2 |
| Open a play gift, Buy or Use Bubble Shampoo | 3 |
| Buy Bubble Soap, Build the Second Tub | 4 |
| Claim a check in gift | 5 |
| Claim a Cat Index reward, Open a crate | 6 |
| Give Jo a pet | 7 |
| Get a free Market item | 8 |
| Chairs, Counter, Find your gift, Level up Jo, Reach Spa Level 2 | 9 |
| Open the Cat Hotel | 10 |
| Build the Third Tub or later, or past the end | past the end |

The table is for a save that did only the quests; one that did more lands further on. With `questTen` off again a save goes to the same quest on the old list (`shampooUse` to Use Bubble Shampoo), and one past the end stays past the end.

**Servers from before the update** do not know the base. They read it as past their own list, show no card (`goalEnd` is on) and keep the place, so no save is harmed. But they also count every open step of `goals_v3` and `onboarding_v4` as done for that save. So:
- `questTen` went on in live on 2026-12-28 with no wait for those servers to empty (Derek, 2026-12-28) and no restart, so `onboarding_v4` is not read for the quests of that day.
- As the new server moves a save, it marks the last step of `goals_v3` as sent without sending it, so an older server leaves that funnel alone.
- `goals_v3` is not read for any day after the switch goes on.

## Funnel
`goals_v4`, 11 steps: `first_goal_shown`, `wash_first_cats`, `hire_jo`, `use_bubble_shampoo`, `build_second_tub`, `claim_daily_gift`, `open_a_crate`, `give_jo_a_pet`, `visit_market`, `reach_spa_level_2`, `open_cat_hotel`. It counts as `goals_v3` does (finished, not paid) and takes only saves that started no older one. `goals_v3` stops as it starts, because all ten funnels a day are used. `onboarding_v4` keeps running, but it counts a quest that is not on the list as done: its play gift, soap, Index, chairs, counter and gift steps fill in by themselves, and so does everything after `cat_hotel`. Read the quests in `goals_v4`.

**Keep or remove, after a week:** keep when more new players still play at 10 minutes than before. If they stop at the Market or just after it, the first thing to try is the Market as the last quest, which puts Spa Level 2 at 4:30.

## What this means for other issues
- **4700** goes first and is still needed: the 10 coin pack and Use in the same window. Here the quest is done when Use is pressed, not after the wash.
- **4707** is settled by this page; issue 4765 builds it.
- **4726** (lead to the play gift) helps until `questTen` is on, then rests.
- **4732** (first customer an Epic) fits quest 1 as it is; its higher pay only makes the opening gift smaller.
- **4733** (builds are instant) should be live first. Without it quests 9 and 10 wait 30 and 10 seconds.
- **4739** must keep a pet crate as day 1 of the Daily gift: quest 6 opens it.

## Picks made
1. Spa Level 2 is the unlock, not the Second Tub: the tub is one more thing in the room, the level changes the whole front and opens the hotel.
2. Prices go down rather than the pay up, so every player sees one price and the pay cannot be saved for something else.
3. The Index has no quest: its own dot shows when a reward waits, and Derek's list of parts to teach did not need it.
4. The last quest is the hotel, not an expedition: the first run takes 10 minutes, too long to stand between a player and the scene.
5. The Market comes before Spa Level 2, a minute later for the unlock, to keep Derek's call that the hotel follows the level. It also ends the list in the player's own spa, where the scene plays.

**Out of scope:** new quests after the ten, a second chapter, Robux anywhere in the list, changes to Spa Level 3.
