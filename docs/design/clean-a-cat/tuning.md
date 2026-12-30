# Clean a Cat tuning (Design-Agent, 2026-11-25, starting values)

Every number in the agreed design (`gdd.md`) lives here. The game reads each one from a single shared config, so a change happens in one place. Derek said "do whatever prices for mono for now can tweak later", so all of these are starting values to test, never promises. Change a row by editing its value, its why and its date. Old values are kept in git history and in `docs/decisions.md` when the change matters.

Coins are the only soft currency. "Cats" in the pace column means customer cats washed by a new player on a phone at a normal pace (Suds is not counted).

How to read a row: **key** is the config name the engineer uses, **value** is the starting value, **why** says what it is tuned for, **changed** is the date of the last change.

## 1. Dirt levels and steps

| key | value | why | changed |
|---|---|---|---|
| `dirt.steps.1` | 3 bar steps: scrub, brush, bow | Level 1 is the tutorial size. About 11 s a cat with starting tools | 2026-12-03 |
| `dirt.steps.2` | 4: scrub, brush, bath (lather then rinse), bow | Level 2 adds the smell, so the bath. About 18 to 20 s | 2026-12-03 |
| `dirt.steps.3` | 5: scrub, brush, bath, claws, bow | Level 3 adds claws (`DirtRules.EXTRA_NEEDS`). Each kind of step shows once, never back to back | 2026-12-03 |
| `dirt.steps.4` | 5, the same as level 3, with the most mud patches (up to 20) | About 25 to 30 s with starting tools, 18 to 21 s with the best tools and builds; well under the 50 s line (issue 1495 check). Was 8 to 10 steps on paper; the bar never built that | 2026-12-03 |
| `dirt.stepSeconds` | 4 to 5 a hand step (see `wash.paceSeconds`) | Was 8 (target) from the first Studio run; the wash pace work of 2026-11-26 set each minigame to 4 to 5 s. Re-time a level 4 wash on the iPhone 12 when Studio testing is back | 2026-12-03 |
| `dirt.chance.Common` | L1 55, L2 30, L3 12, L4 3 | Most early cats are quick, so the first minutes keep moving | 2026-11-25 |
| `dirt.chance.Uncommon` | L1 40, L2 35, L3 18, L4 7 | | 2026-11-25 |
| `dirt.chance.Rare` | L1 25, L2 35, L3 28, L4 12 | "Rarer cats are more often dirty" | 2026-11-25 |
| `dirt.chance.Epic` | L1 10, L2 30, L3 35, L4 25 | | 2026-11-25 |
| `dirt.chance.Legendary` | L1 0, L2 15, L3 35, L4 50 | The rarest are a real job | 2026-11-25 |
| `dirt.chance.Special` | L4 100 | Special visitors are always very dirty | 2026-11-25 |
| `dirt.tutorial` | Suds L1 (3 steps), first customer L1 Common (3 steps), second customer L2 (4 steps) | The tutorial uses only the simple 3 or 4 | 2026-11-25 |
| `wash.paceSeconds` | 4 to 5 per hand step (switch `washPace`, issue 865) | Derek's playtest of 2026-11-26: "the brushing fur minigame goes way too fast they should take around 4-5 seconds each minigame". The scrub comes into the range too (Derek's "each minigame"; the coordinator's check) | 2026-11-26 |
| `wash.scrubRub` | 2 studs of sponge a mud patch (was 3.6, with scrubFeel) | Old about 8 s once learned, new about 4.5 s. The first tutorial scrub still takes longer while the player learns the drag, which is fine | 2026-11-26 |
| `wash.brushStrokes` | 8 strokes, 0.45 s apart at least (was 3 and 0.2); Pro Brush 6 (was 2) | Old: about 1 s. New: a 3.2 s floor no fast finger beats, about 4.5 s at a normal stroke. The Pro Brush keeps its share, 2 of 3 is 6 of 8 | 2026-11-26 |
| `wash.latherTravel` | 26 studs of rubbing (was 12) | Old about 2 s, new about 4.5 s | 2026-11-26 |
| `wash.rinseReach` | 1.0 sponge reach (was 1.6) | The spray pops a narrower ring, so the rinse is a sweep, about 4 s (was about 2) | 2026-11-26 |
| `wash.foamUp` (issue 2074, switch `foamSplit`) | the scrub only takes mud off; Foam up is its own step after it for every customer cat, 17 studs of rubbing with the soap bar for a full bar, the same for every player and tool; then the rinse. Order: scrub, foam up, rinse, claws, brush, bow, picture. Suds keeps his wash | About 3 s of rubbing (26 studs is about 4.5 s). The server counts Foam up as a hand step for the wash grade, so the longer wash costs no star | 2026-12-08 |
| `wash.clawHold` | 0.8 s a paw (was 0.5) | Four paws with the moves between, about 4.5 s (was about 3) | 2026-11-26 |

Each row of chances adds up to 100.

## 2. Customers, rarity and the bench

| key | value | why | changed |
|---|---|---|---|
| `rarity.chance` | Common 60, Uncommon 25, Rare 11, Epic 3.5, Legendary 0.5 | Unchanged from the current `CatRules.CHANCES`; the star tiers stay as they are | 2026-11-25 |
| `stars.perCustomer` | the wash's grade, 1 to 3, plus the rarity's stars over 1 (Common and Uncommon 1 to 3, Rare 2 to 4, Epic 3 to 5, Legendary and special 5 to 7); switch `gradeStars`, issue 868. Off: the rarity's stars (1, 1, 2, 3, 5, 5) | Derek 2026-11-26: "it should be +3 stars if I got a 3 star". The card said +1 star under a 3 star wash | 2026-11-26 |
| `stars.tiers` | rarer customers from 45 and 120 spa stars with `gradeStars` (15 and 40 off) | About three times the stars, so the tiers start three times higher and still land near the 15th and 40th customer. The full recap card still covers the first three customers | 2026-11-26 |
| `bench.size` | 3 at the start, plus one per built tub (`build.tub.effect`), at most 6. With the customer loop switch (issue 1247): 6 as soon as the tutorial ends, and a built tub no longer adds a place (it keeps its faster refill and +2 coins) | "Three or four cats wait"; a full line from the start gives more choice with the shorter bars | 2026-11-29 |
| `bench.refillSeconds` | 6 | A new customer walks in about 6 s after one is taken | 2026-11-25 |
| `bench.tutorialSize` | 1, then 2 at 2:00 | Matches the first session timeline | 2026-11-25 |

## 3. Pay for one cat

Pay = base × stars × early pick × dirt, rounded, then + bow + tip + tub bonus (`build.tub.effect`, hand washes only). Friends then add their bonus on the total. With switch `boostWholeWash` (issue 2969) the coin perks (tub looks, Grooming Room, Winter Bells wash coins) multiply that whole first part, not the base alone; with `tipFloor` a Build tip perk pays at least 1 coin per full 10% (`features/late-upgrade-pay.md`).

| key | value | why | changed |
|---|---|---|---|
| `pay.base.Common` | 10 | Unchanged from today's `CatRules.PAY` | 2026-11-25 |
| `pay.base.Uncommon` | 15 | | 2026-11-25 |
| `pay.base.Rare` | 25 | | 2026-11-25 |
| `pay.base.Epic` | 40 | | 2026-11-25 |
| `pay.base.Legendary` | 80 | | 2026-11-25 |
| `pay.base.Special` | 120 | "Pay the most" | 2026-11-25 |
| `pay.tip` | Common 2, Uncommon 3, Rare 5, Epic 8, Legendary 15, Special 20 | Unchanged where it exists | 2026-11-25 |
| `pay.stars` | 1 star ×1.0, 2 stars ×1.1, 3 stars ×1.2 | Speed is a bonus, never a cut: a slow young player still gets full base pay | 2026-11-25 |
| `pay.starTimes` | 3 stars at 12 s or less per step on average, 2 stars at 20 s or less, else 1 | Per step so a 10 step cat is not harder to star. The clock runs only while a hand step (scrub, brush, lather, rinse, dry, claws) is on screen; the cat landing, the bow, the photo and any tip or card are not counted (Review-QA on PR 545) | 2026-11-25 |
| `pay.starsTutorial` | Suds and the first two customers always get 3 stars | The tutorial teaches, it never grades | 2026-11-25 |
| `pay.early` | ×1.25 when taken in the first 10% of its heart bar. With barSpacing, a bar that starts late (spaced behind the one ahead) shows full until it starts, and a pick while it is full counts as early | Derek: a big bonus for an early pick; a normal wait costs nothing. A full bar reads as early to the player, so it pays as early (Review-QA, PR 578) | 2026-11-26 |
| `pay.dirt` | L1 ×1.0, L2 ×1.25, L3 ×1.6, L4 ×2.0 | More steps pay more per cat and about the same per second | 2026-11-25 |
| `pay.bow` | plain ribbon +2 | Every hand washed cat gets a bow | 2026-11-25 |
| `pay.friend` | +10% per friend in the server, at most +30% | "About 10% for each friend" | 2026-11-25 |

Worked example (the recap mockup): an Uncommon at level 3, 3 stars, picked early: 15 × 1.2 × 1.25 × 1.6 = 36, + bow 2, + tip 3 = 41 coins.

## 4. Heart bar (how long a cat waits)

| key | value | why | changed |
|---|---|---|---|
| `heart.seconds.first10min` | 240 for every cat | Long early bars so a new player on a phone does not lose cats | 2026-11-25 |
| `heart.noLeaveBefore` | 10 min of play in the first session | Before then a bar stops at its last sliver and the cat stays grumpy but never leaves (Review-QA, issue 531) | 2026-11-25 |
| `heart.releaseStagger` | +15 s of grace per place in the line (first in line 0, second +15 s, third +30 s, fourth +45 s) | When the first 10 minutes end, cats held on their last sliver get their grumpy share back; without a stagger they would all leave on the same tick (Review-QA on PR 543). One cat at a time reads kinder | 2026-11-25 |
| `heart.seconds` | Common 150, Uncommon 140, Rare 120, Epic 100, Legendary 90. With the customer loop switch (issue 1247): Common 90, Uncommon 85, Rare 75, Epic 65, Legendary 60, and every waiting bar stops while the player's own tub holds a cat being washed (`washPause`) | Rarer cats are more tempting and a bit more urgent. Derek wants the line to turn over more; the pause keeps a slow washer from losing cats while busy | 2026-11-29 |
| `heart.lastShare` | 5% (switch `emptyLeaves`) | A wash holds every waiting bar except one with this much or less left: that one runs out and the cat leaves, so no cat stands at 0 (Derek, issue 4633) | 2026-12-25 |
| `heart.seconds.firstSpecial` | 600 | "Long heart bar so nobody rushes" | 2026-11-25 |
| `heart.seconds.special` | 240 | | 2026-11-25 |
| `heart.grumpyAt` | 30% left | The cat's face turns grumpy | 2026-11-25 |
| `heart.pauseDuringTutorial` | yes | Nothing drains while a tutorial step is up | 2026-11-25 |

## 5. Bows

| key | value | why | changed |
|---|---|---|---|
| `bow.Ribbon` | free, +2 | Everyone has it from the start | 2026-11-25 |
| `bow.Silk` | 150 coins, +4 | About 6 cats of income at that stage; pays back in under 75 cats | 2026-11-25 |
| `bow.Satin` | 600 coins, +7 | | 2026-11-25 |
| `bow.Golden` | 2,000 coins, +12 | | 2026-11-25 |
| `bow.steep` (switch `toolSteep`, issue 4014) | Silk 300, Satin 2,500, Golden 10,000 (were 150, 600, 2,000) | Derek 2026-12-22: tool upgrades cost more, the later ones most; the bows share their tab. Bonuses stay | 2026-12-22 |
| `bow.workers` | Workers tie no bow | Keeps washing by hand worth it (open question 3) | 2026-11-25 |

## 6. Tools (coins, kept forever)

One hand tool per kind of step, as in the Tools window mock (`tools.html`). Each starts at level 1 and has two upgrades; a level makes that step about 15% quicker (fewer strokes or a wider scrub), which helps stars. The old Bubble Soap and Pro Brush become Sponge level 2 and Brush level 2.

| key | value | why | changed |
|---|---|---|---|
| `tool.Sponge` | L2 30 (was 45 here; the code always sold it at 30, issue 2969), L3 250 | Sponge L2 is the first purchase, after about 2 cats (pace) | 2026-12-13 |
| `tool.Brush` | L2 120, L3 600 | | 2026-11-25 |
| `tool.Tweezers` | L2 120, L3 600 | | 2026-11-25 |
| `tool.Shower` | L2 250, L3 1,200 | | 2026-11-25 |
| `tool.Dryer` (switch `dryerLevels`, issue 4729) | L2 600, L3 2,000; the dry takes 3.5 s, then 2.5 s, then 1.6 s | A bigger step than the others' 15%, so it is felt; 1.6 s stays over the server's least second a step | 2026-12-27 |
| `tool.NailClipper` | L2 400, L3 1,500 (no star gate, issue 2969) | Claws are in every wash now; the price places it | 2026-12-13 |
| `tool.levelSpeed` | −15% step time per level | | 2026-11-25 |
| `tool.GoldenSponge` | game pass 99 Robux, the Sponge at its best plus gold bubbles, +20% on cats washed by hand | Pass, never sold for coins | 2026-11-25 |

### 6a. Steeper prices (issue 4014, switch `toolSteep`, needs `toolRows` and `toolLevels`)

Derek, 2026-12-22: "also make tools upgrades (later ones especially more expensive)". `ToolRules.STEEP_PRICES` and `BowRules.STEEP_PRICES`; speeds and bonuses stay, and a level already owned is kept.

| tool | L2 base, `toolRows`, `toolSteep` | L3 base, `toolRows`, `toolSteep` |
|---|---|---|
| Sponge | 30, 30, **30** | 250, 600, **2,500** |
| Brush | 120, 300, **400** | 600, 1,500, **6,000** |
| Shower | 250, 600, **1,200** | 1,200, 3,000, **12,000** |
| Clipper | 400, 900, **2,000** | 1,500, 4,000, **20,000** |
| Dryer (issue 4729) | 600, 900, **2,000** | 2,000, 4,000, **20,000** |

Why these: section 24's stretch (34 customers and a special in 11.5 minutes) is about 8,400 coins an hour of steady washing at tier 1 and about 12,000 with late builds (`features/late-upgrade-pay.md`, about 30% more). With `toolRows` every tool and bow together cost 13,680 coins, about an hour and a half; now 56,930, about five to six hours. The top tools stand beside the builds of the same stage (Grooming Room 12,000, Spa Tier 3 20,000) and under Gold Tubs (40,000). The Sponge's level 2 is the first buy of the first session and does not move; the Brush's is the goal "Upgrade the Brush" and moves by 100 only.

The Bows card in the Tools window sells the next bow tier from section 5 (the mock's "300, +3" becomes Silk, 150, +4).

## 7. Workers

| key | value | why | changed |
|---|---|---|---|
| `worker.Jo.price` | 150 coins, station included; 300 with the switch `joPrice` (issue 841) | First worker after about 15 cats. The early gifts (check in 50 at 3:45, like reward 150 from about 4:40, quests from 6:00) put a 150 coin Jo at about cat 6; 300 puts him at cat 10 to 15 | 2026-11-26 |
| `worker.Jo.openingGift` | with the switch `openingBonus` (issue 913): a brand new spa's first customer adds a one-time "Grand opening gift" line that tops the player up to Jo's price (300 with `joPrice`), about 284 coins | Derek 2026-11-26: "make it so you can afford 300 coins after your first wash". This replaces the about 15 cats target: Jo is the first buy, at about 1:30, with a Suds guide card, the trail to his pad and Jo walking up. Jo then earns about 3 coins a cat for the player, so the Second Tub (60) comes about 4 cats later and Sam (1,200) stays near minute 45 | 2026-11-26 |
| `worker.Sam.price` | 1,200 coins, station included | | 2026-11-25 |
| `worker.Lou` | game pass 249 Robux, station included | Works exactly like Jo and Sam | 2026-11-25 |
| `worker.washSeconds` | L1 50, L2 75, L3 110, L4 150 | About twice the player's time at the 8 s step target | 2026-11-25 |
| `worker.share` | 25% of base × dirt at level 1, +3% each level | No stars, early pick, bow or tip for workers | 2026-11-25 |
| `worker.levelCost` | L2 200, L3 500, L4 1,200, L5 3,000 | | 2026-11-25 |
| `worker.levelSpeed` | −5% wash time each level (L5 = ×0.8) | | 2026-11-25 |
| `worker.maxLevel` | 5 | | 2026-11-25 |
| `worker.modes` | about to leave, rarest, dirtiest, first in line (default first in line) | | 2026-11-25 |
| `worker.nameLength` | 3 to 16 letters, filtered | | 2026-11-25 |
| `worker.reserve` | a customer the player picked (Who's next? or Wash next) is kept for the player for 15 s or until it reaches the player's tub; workers take the next one by their mode | A worker never takes the cat the player is walking to (Review-QA on PR 562) | 2026-11-26 |
| `worker.windowFromHud` | the Helpers window opens from its HUD button anywhere in the spa; Picks and Level up work from there with no distance check (the server still checks ownership, coins and the rate limit) | A menu choice is not a world interaction; a greyed button that asks the player to walk to a station would read as broken | 2026-11-26 |
| `worker.count` | 3 at most (Jo, Sam and Lou) | | 2026-11-25 |
| `worker.petCap` | a worker's pet boosts add together and are capped at +30% | Two pets with the second slot pass, star ups included, never pass the cap | 2026-11-25 |
| `worker.doubleCoins` | 2x Coins, the Golden Sponge and the tub bonus apply only to cats washed by hand, never to worker pay or the tip jar | Keeps the guard rail true for pass owners | 2026-11-25 |

Guard rail check (must stay true, with margin): a player washing Common level 2 cats by hand, with no passes, at today's pace (4 bar steps, about 19 s a cat, rechecked 2026-12-03) at 2 stars makes about 0.93 coins a second ((10 × 1.25 × 1.1 + 4) / 19 s). Three level 5 workers at the pet cap take 75 × 0.8 = 60 s a cat and make 3 × (12.5 × 0.37 × 1.3 / 60 s) ≈ 0.30 coins a second, about 32% of the player (was 61% at the old 36 s wash). Pet and Index helper speed (section 10, up to +20% together) makes it about 0.36, 39%. Any change to `worker.*`, `pet.*`, `pay.*` or `dirt.stepSeconds` re-runs this sum.

Guard rail with `foamSplit` (issue 2074, re-run 2026-12-08 by Gameplay, estimates from the pace numbers, not timed on a phone): the guard rail's Common level 2 cat already has the bath, so its lather only gets shorter (26 studs to 17, about 1.5 s less): about 17.5 s a cat and 1.01 coins a second, so workers are about 30% (36% with helper speed, 43% with `bigSteps`). A level 1 cat now gains Foam up (about 3 s), the rinse (about 4 s) and two shakes (1.4 s): about 8.5 s more. Common level 1 by hand at 2 stars is (10 × 1.1 + 4) / about 19.5 s ≈ 0.77 coins a second; three level 5 workers on level 1 cats make 3 × (10 × 0.37 × 1.3 / 60 s) ≈ 0.24, about 31% (37% with helper speed, 45% with `bigSteps`). Under half in every case, so the rail holds. New hand rate for Design: about 0.77 to 1.0 coins a second for Common cats at 2 stars, with level 1 cats about 25% slower to wash than today.

## 8. Builds and Finish now

| key | value | why | changed |
|---|---|---|---|
| `build.SecondTub` | 60 coins, 15 s (was 90) | The first short station build, after about 5 cats (about 5:30), so the first session shows a real upgrade inside its first minutes. Sync's fresh save on 6fcbac1 earned about 16 coins a cat, not 23, and reached 90 only at 8:20 (issue 660). Must stay 15 s or less: Finish now hides under 15 s left, so no Robux price shows in the first minutes (Review-QA, issue 531); a longer time goes to Derek first | 2026-11-26 |
| `build.ThirdTub` | 1,000 coins, 30 min | The first long build, offered about minute 15 | 2026-11-25 |
| `build.FourthTub` | 5,000 coins, 4 h | "Up to four tubs" | 2026-11-25 |
| `build.VipRoom` | removed | Derek, 2026-11-27 (issue 1063): "remove the vip room entirely and switch it to just be one door at the back". The back wall keeps one door, the cat hotel's (issue 1049). Special visitors stay and are served in the main spa | 2026-11-27 |
| `build.Garden` | 6,000 coins, 4 h (was 25,000 coins, 24 h; 20 h with buildCatalogue) | Decor only since the tip jar went (issue 2400): it sits under every effect build in its band (Cat Cafe Corner 9,000 and 6 h, Grooming Room 12,000 and 8 h) and above the Front Garden (2,500, 1 h). Players who built it keep it | 2026-12-09 |
| `build.slots` | 1 builder; 2 with the Second Builder pass; with switches `builderGone` and `buildInstant` (issue 4735) neither: builds are done at once and the pass is gone | | 2026-11-25 |
| `finishNow.price` | ≤2 min 5, ≤1 h 15, ≤4 h 35, ≤12 h 75, more 99 Robux; hidden under 15 s left | The edges Derek picked on the plan page (q2-skipprice, 2026-11-25); the code had 5 min, 30 min, 2 h and 8 h until issue 881. A fresh Third Tub (30 min) costs 15, a Fourth Tub or the Garden (4 h) 35. Waiting is always free | 2026-11-26 |

What each build does once finished (answers Gameplay-Engineer on issue 515, 2026-11-26):

| key | value | why | changed |
|---|---|---|---|
| `build.tub.effect` | each built tub adds one bench place (3 at the start, then 4, 5, 6), takes 1 s off `bench.refillSeconds` (6, 5, 4, 3) and adds +2 coins to each cat the player washes by hand (after rounding, with the bow and tip; never to worker pay or the tip jar) | More cats to choose from and a busier spa as the player and workers wash more; the bench never goes past 6 | 2026-11-26 |
| `build.VipRoom.effect` | removed with the room | Special visitors keep their normal pace (every 8 to 15 min of play). Their washed cats still fill the special visitors' page in the Cat Index, so nothing a player earns is lost (issue 1063) | 2026-11-27 |
| `build.Garden.effect` | decor ("Looks nice"): the player's and workers' pets play there. It made the tip jar hold 12 hours and fill 25% faster until the jar was removed (issue 2311); now 6,000 coins and 4 h (issue 2400) | The jar is gone (Derek, 2026-12-08) | 2026-12-09 |
| `build.oldStations` | Brush Table, Dryer, Bubble Bath and Pawdicure leave the Build board while `dirtLevels` is on (every step is in from the start); with it off they stay as they are | No build that is only a hidden pay bonus | 2026-11-26 |

`bench.size` above becomes 3 plus one per built tub. `bench.tutorialSize` wins until the tutorial ends; only then does `bench.size` apply (a first-session change, so behind its own switch, rule 16). The guard rail in section 7 holds: tubs add bench places, not washers.

### The cat hotel behind the back door (issues 1042, 1049 to 1051, switch catHotel, needs expansionDoor)

Derek picked it on the plan page (2026-11-27, q2-expansion2) and took these starting numbers (q2-hotelnums), with his note "Make it take construction time also like other builds". It is tuned after he plays it on dev. The full spec is in the shared files: Design-Agent/cat-hotel/cat-hotel-spec.md.

| key | value | why | changed |
|---|---|---|---|
| `hotel.unlock` | 1,500 coins (50 on dev), a timed build of 20 min (10 s with switch `hotelQuick`, issue 4188) | The back door's coin unlock. The build card, timer and Finish now are the same as every other build | 2026-11-27 |
| `hotel.rooms` | 2 at the unlock; room 3 is 3,000 coins and 30 min, room 4 is 8,000 coins and 1 h | More rooms make a long goal | 2026-11-27 |
| `hotel.stay` | 1 h, 4 h or 8 h, picked at check in | Picking a stay before leaving and coming back to collect is the day 2 reason to return | 2026-11-27 |
| `hotel.pay` | 60, 200 or 360 coins × rarity (Common 1, Uncommon 1.25, Rare 1.5, Epic 2, Legendary 3) | Pays out at check out, even offline; less an hour than washing by hand, so playing stays best | 2026-11-27 |
| `hotel.gift` | one gift at check out, chances shown: 1 h bonus coins 90%, bow 8%, crate 2%; 4 h 75/18/7; 8 h 65/23/12 | Free and earned, never bought, so no Robux and nothing paid sits inside the hotel | 2026-11-27 |
| `hotel.guests` | normal cats only, never special visitors; one wash at check in | Special visitors stay in the main spa | 2026-11-27 |
| `build.Garden.spot` | the Garden stands on the old VIP site, right of the hotel, and is reached through a side gate in the hotel's right wall (SpotGardenSide) | The back wall keeps one door, as Derek asked (issue 1063); the strips beside the spa are only 3 studs wide, so there is no side yard. Model-Agent's option A, picked by Design-Agent 2026-11-27; Derek can still pick a second back door instead | 2026-11-27 |

### 8b. Build catalogue (switch `buildCatalogue`, Derek 2026-11-30: each entry says what it is, its bonus, cost and time)

Design-Agent's calls on Gameplay-Engineer's draft (shared folder Gameplay-Engineer/build-catalogue-2026-11-30.md), recorded as built on main (BuildRules, CatalogueRules; PRs 1401, 1403 and 1405), 2026-12-01. Each row with its own switch says so.

| Key | Value | Why | Date |
|---|---|---|---|
| `catalogue.rinser` | One tier slot (switch `rinser`): Hand Jug 200 coins 10 s, Hose 900 coins 5 min, Rain Shower 3,000 coins 30 min, Spa Jets 9,000 coins 2 h. Rinse 5%, 10%, 20%, 30% faster | Draft row 11 (Rain Shower Head) is folded in as tier 3, so one thing is never sold twice. Hand step speed from builds is 30% at most (SPEED_CAP) | 2026-12-01 |
| `catalogue.washer` | Not built. Proposed: one tier slot on the Tools board, Sponge (start), Mitt 250 coins 5 min, Bubble Glove 1,200 coins 30 min, Golden Glove 5,000 coins 2 h, scrub faster inside SPEED_CAP | The sponge is the start tier, never a price | 2026-11-30 |
| `catalogue.counter` | One tier slot: Wood 300 coins 5 min, Painted 1,500 coins 30 min, Marble 6,000 coins 3 h, Gold Marble 20,000 coins 12 h. +2%, +4%, +6%, +8% tips; only the best tier counts | Draft row 13 (Marble Counter) is folded in as a tier | 2026-12-01 |
| `catalogue.towels` | Warm Towel Rack (switch `towelRack`), 1,800 coins, 45 min: +10% tips on cats that needed drying | Stars are whole numbers, so a star bonus would round to nothing or jump | 2026-12-01 |
| `catalogue.frontGarden` | 2,500 coins, 1 h: waiting heart bars last 15% longer | As drafted | 2026-11-30 |
| `catalogue.sign` | One tier slot (switch `doorSign`): Wood 800 coins 10 min, Neon 4,000 coins 2 h, Gold 15,000 coins 8 h. "A few more rare cats", "More rare cats", "Lots more rare cats": the Rare or better share up 5%, 10%, 15% (RARER_CAP 0.15) | Customer rarity is not a paid random item (no Robux) | 2026-12-01 |
| `catalogue.groomingRoom` | Grooming Room (switch `groomingRoom`), 12,000 coins, 8 h: +15% coins on Rare and rarer cats. No new step for now | A new Style step needs UI and motion work; it can follow as its own feature | 2026-12-01 |
| `catalogue.cafeCorner` | Cat Cafe Corner (switch `cafeCorner`), 9,000 coins, 6 h: "Customers come sooner and wait 10% longer": the next customer walks in 1 s sooner (never under 2 s) and heart bars are 10% longer | The bench is already at 6 once the tubs are built, so a bench place would do nothing | 2026-12-01 |
| `catalogue.sunDeck` | Rooftop Sun Deck (switch `sunDeck`), 8,000 coins, 5 h (was 45,000, 20 h): decor ("Looks nice"). It filled the tip jar 25% faster until the jar was removed (issue 2311) | The jar is gone (Derek, 2026-12-08); decor only sits under the Cat Cafe Corner (9,000, 6 h), which has an effect (issue 2400). Players who built it keep it | 2026-12-09 |
| `catalogue.decor` | The Decor tab (switch `buildTabs`). Potted Plants 150 coins 2 min +1% tips; Bubble Wallpaper 600 coins 15 min +2% tips; Rug Set 400 coins 10 min, looks only; Fish Tank 800 coins 8 h, heart bars 10% longer; Chandelier 7,500 coins 4 h +3% tips | As built | 2026-12-01 |
| `catalogue.caps` | Tips from builds and decor together at most +20% (TIPS_CAP), heart bar length at most +30% (PATIENCE_CAP); pets are separate (PET_CAP) | Growth on #1369: builds stay a nice extra; washing stays the best pay | 2026-12-01 |
| `catalogue.card` | Each card: name, one "what it is" line, the bonus ("+2% tips", "Rinse 10% faster"), cost and time on the button. A tier slot shows "Tier 2 to 3" as in tierSlots | Derek's ask: what it is, its bonus, cost and time at a glance | 2026-11-30 |

### 8c. Every build at once (switch `buildInstant`, issue 4733, Derek 2026-12-27: "make everything purchased instant")

With `buildInstant` on no build has a time: it stands the moment it is bought. No price changed. This lists what the wait used to do, for a later price call. Prices and waits are dev's of 2026-12-27.

| builds | price, wait that is gone | does the price need a look |
|---|---|---|
| Gold Marble Counter | 40,000 coins, 6 h | No: the coins are hours of washing by themselves |
| Fish Tank | 1,600 coins, 6 h | Yes, first: the wait was most of its cost, and it gives heart bars 15% longer |
| Garden | 6,000 coins, 4 h | Hidden while `roomsGone` is on. Decor only, so no |
| Chandelier | 15,000 coins, 4 h | No: under the counters' prices for a smaller bonus |
| Spa Jets | 12,000 coins, 2 h | No |
| Fourth Tub | 5,000 coins, 1 h | Yes: with the Third Tub (1,000 coins, 5 min) it can now follow in one sitting |
| Marble Counter | 12,000 coins, 1 h | No |
| Covered Bench | 5,000 coins, 1 h | No |
| Gold Spa Sign | 22,000 coins, 1 h | No |
| Spa Level 3 | free, 1 h | It costs nothing and now takes no time: it comes with the last build it needs |
| Rain Shower, Bubble Wallpaper | 4,000 coins, 30 min; 1,500 coins, 15 min | No |
| the four tub looks | built at once since `tubNow` (issue 3729) | No |
| every other build | 5 min or less | No |

What to read after a week on live: how many days it takes to own every build. The waits spread that over days (about 24 hours of building with one builder), so coins alone now set the pace. `buildDay` (Speedy Build Day) leaves the day set while `buildInstant` is on, because it would give nothing.

## 9. Special visitors

| key | value | why | changed |
|---|---|---|---|
| `special.first` | 4:00 of the first session, scripted | Inside the first five minutes | 2026-11-25 |
| `special.firstCrate` | 100% (the first one only) | Derek: "script the first one to drop a crate" | 2026-11-25 |
| `special.every` | a random 8 to 15 min of play after the first | Now and then | 2026-11-25 |
| `special.back` with `moreSpecials` (issue 4703) | the first visitor of each later visit: a random 2 to 4 min of play after the join | Derek: "the special cats rarely come and to make it more common". The wait of 8 to 15 min started over at every join, so a 10 minute visit met nobody 7 times in 10 | 2026-12-28 |
| `special.often` with `moreSpecials` | then a random 5 to 8 min after the last one left or was washed (6.5 on average, was 11.5) | Nearly twice as often in a long visit, still an event | 2026-12-28 |
| `special.first` with `specialSoon` (issue 5214) | 1:50 of the first session, a few cats after the first customer's Epic (`firstEpic`); dirt level 1, so no blow dry (level 2 still had it on the player's device) | Derek: "make a scripted special customer early and them more common so people stay seeing cool cats". Most new players who leave do it in minutes one to three, during a wash, so its cat waits in view then and its own wash is short | 2026-12-29 |
| `special.firstCrate` with `specialSoon` | with the second special washed, not the first | A crate lights up Pets, in the middle of "Hire Jo" and "Use Bubble Shampoo" | 2026-12-29 |
| `special.back` with `specialSoon` | a random 1 to 2 min of play after a later join | Seen even in a short visit | 2026-12-29 |
| `special.often` with `specialSoon` | then a random 3 to 5 min after the last one left or was washed | Half as many again as `moreSpecials` | 2026-12-29 |
| `special.atOnce` | 1 per spa | | 2026-11-25 |
| `special.crateChance` | 5% | "A crate from a visitor is rare" | 2026-11-25 |

Visitors met in one visit to a save past its first one, before and with `moreSpecials` (each stays about a minute; `SpecialRules.spec` plays 4,000 visits): 5 min 0 and 1.0; 10 min 0.3 (none 71%) and 1.3 (none 0%); 20 min 1.1 and 2.9; 30 min 2.0 and 4.0; 60 min 4.4 and 8.1. A new save keeps its scripted visitor at 4:00 and meets 2 in 15 min, was 1.3.

What it does to the rest: a special pays about four average customers (section 24), so an 11.5 minute stretch pays about 5% more, about what `payBalance` had taken off it. Pay, crate chance and every rarity chance stay, Legendary's too (issue 3400), so no shown chance changes. The Special page's half (6 of 12) takes about 8 visitors and all of it about 37: about 1 and 4.7 hours of long visits, was 1.6 and 7.8. The Catnip Bubble Bomb still is the only way to call a Rare or better customer; it never brings a special.

With `specialSoon`, visitors met in one visit to a save past its first one, before and now: 5 min 1.0 and 1.0; 10 min 1.3 and 2.0; 20 min 2.9 and 4.1; 30 min 4.0 and 6.2; 60 min 8.1 and 12.2. A new save meets its first at 1:50, was 4:00.

What that does to the rest: an 11.5 minute stretch meets about 2.5, was 1.8. Each takes the place of one average customer and pays about 100 coins more (section 24), so the stretch pays about 70 coins or 4% more; the new save's first pays less than a later one, being dirt level 1. All the Special page takes about 3 hours of long visits, was 4.7. The daily and weekly special quests pay no more, only sooner. Pay, the 5% crate and every rarity chance stay, so no shown chance changes.

## 10. Crates and pets

| key | value | why | changed |
|---|---|---|---|
| `crate.price` | 49 Robux, or 5 for 199 | From the design; hidden where paid random items are restricted | 2026-11-25 |
| `crate.chance` | Common 50 (two pets, 25 each), Uncommon 26 (two, 13 each), Rare 16 (two, 8 each), Epic 6 (one), Legendary 2 (one) | Adds to 100; shown as percentages before any buy or open | 2026-11-25 |
| `crate.good` | the day 2 crate: Common 30, Uncommon 30, Rare 24, Epic 12, Legendary 4 | Earned only, never sold; its own chance list shows | 2026-11-25 |
| `pet.boost` | Common +5%, Uncommon +8%, Rare +12%, Epic +16%, Legendary +20% | Every pet's boost is its rarity's, so the crate's chance list shows each pet with its chance and its boost. With a worker, on that worker's pay (capped, section 7); with the player, on tips. Boosts add, never multiply | 2026-11-25 |
| `pet.perks` | Clover +5% tips. Ghost +5% tips, +5% patience. Ooze +8% tips, +5% faster wash. Glitch +8% tips, +3% rare cats. Starcoat (gift) +8% tips, +5% patience. Angler +12% tips, +5% rare cats. Nebula +12% tips, +10% patience. Dragon +16% tips, +5% rare cats, +5% faster helpers. Midas (Starter Pack) +16% tips, +5% rare cats. Blaze +20% tips, +10% rare cats, +10% faster helpers | Derek 2026-12-02 (issue 1503): "make it so pets do more then just + money amount ... can have mixed things". Every pet keeps its tip line from `pet.boost`, so nobody's pet gives less; rarer pets add a second or third perk. Star 2 and 3 multiply every line (×1.5, ×2). Beside a helper only the tip line counts, on that helper's pay as today; the other perks work beside the player. Perks come from kind and star, so no save change | 2026-12-03 |
| `pet.perkKinds` | tips (coins from each hand washed cat), rare cats (the customer roll leans rarer, as the Spa Sign does), patience (heart bars last longer), faster wash (hand steps quicker), faster helpers (helpers wash quicker) | All five reuse effects the build catalogue has. Words on screen, one a line: "+5% tips", "+3% rare cats", "+5% patience", "+5% faster wash", "+5% faster helpers" | 2026-12-03 |
| `perk.caps` | pets and the Index together: rare cats +20%, patience +25%, faster wash +20%, faster helpers +20%. Tips follow `pet.boost`'s rules | Their own caps, on top of the builds' caps (`CatalogueRules`), so a player with the top Spa Sign still gains. Faster wash stacks with the builds' 30% hand speed: at both caps a level 4 wash is about 15 s, still a real job | 2026-12-03 |
| `pet.starUp` | 3 of the same pet fuse into star 2 (boost ×1.5), 3 star 2 into star 3 (boost ×2) | Fusing is free and fixed | 2026-11-25 |
| `pet.slots` | 1 for the player, 1 per worker; 2 each with the pass | | 2026-11-25 |

Pet names and looks come from Model-Agent. The rarity split above fixes the chances whatever the names are.

## 11. Quests

| key | value | why | changed |
|---|---|---|---|
| `quest.daily` | 3 a day with switch dailyThree (issue 1580; a day already drawn keeps its two), else 2 a day from the pool, reset at midnight in the player's time zone: the server saves the offset once at first join (from the client clock, clamped to whole hours from −12 to +14) and never takes a new one, so changing a clock cannot reset quests early | "A couple of daily quests" | 2026-11-25 |
| `quest.dailyPool` | Wash 5 customer cats 50, Put a bow on 3 cats 40, Wash 2 cats at dirt level 3 or 4 60, Get 3 stars 4 times 50, Take 2 cats early 40 | All doable in one 20 min session. Each quest keeps its coins with three a day: the day's quests pay about 145 coins instead of about 95 (the pool's average is 48), the extra 50 is about three cats' pay at the early 16 coins a cat (issue 660), so no coin ladder price moves; Review-QA's next balance check reads it | 2026-12-03 |
| `quest.weekly` | Get 3 stars on 20 cats 300, Wash 2 special visitors' cats 300, Wash 10 cats at dirt level 4 300 | Reset Monday 00:00 UTC | 2026-11-25 |
| `quest.weeklyCrate` | a normal crate when all three weekly quests are done | Earned, never sold for Robux | 2026-11-25 |

### 11b. Guide quest (issue 1581, switch guideQuest, off by default)

Derek 2026-12-03: "a rotating quest which should guide the player is the one shown on the quest menu on side of screen it should be in an order of progression". One step at a time, shown alone in the side panel (the quest tracker) with its picture and progress; the dailies and weeklies stay in the Quests menu. A step done pays its coins at once (as quests do: a notice, no Claim tap) and the next starts. Nothing opens by itself and nothing is pressed for the player; each line says what to do, the picture shows it. A save that has already done a step skips it (Gameplay reads the save: hired workers, built items, tool levels, pets, Index claims); counting steps start from 0 when they become the current step. Steps 1 to 4 overlap the first session, hence the switch (rule 16).

| step | line on screen (picture) | done when | coins | why here |
|---|---|---|---|---|
| 1 | Wash 3 cats (Sponge) | 3 cats washed by hand | 20 | Derek's first example; the tutorial's own three cats |
| 2 | Hire Jo (Helper) | Jo hired | 25 | The opening gift makes him the first buy (`worker.Jo.openingGift`) |
| 3 | Upgrade your Sponge (Sponge) | Sponge at level 2 | 20 | 30 coins, about 2 cats (pace table) |
| 4 | Build the Second Tub (Build) | Second Tub built | 30 | 60 coins, about cat 5 |
| 5 | Wash 10 cats (Sponge) | 10 more cats by hand | 40 | Plays the new tub in |
| 6 | Put a bow on 3 cats (Bow) | 3 bows put on | 30 | Bows are coins the player can choose to earn |
| 7 | Wash a dirty cat (Mud) | a dirt level 3 or 4 cat washed | 40 | Shows the bigger pay of dirtier cats |
| 8 | Open a crate (Crate) | a crate opened | 50 | The first crate arrives in the first session (special visitor or check in) |
| 9 | Give Jo a pet (Pets) | a pet in a helper's slot | 40 | Teaches the slots and the helper pay boost |
| 10 | Level up Jo (Helper) | Jo at level 2 | 60 | 200 coins |
| 11 | Start the Third Tub (Build) | the Third Tub started | 100 | 1,000 coins, offered about minute 15, the first long build |
| 12 | Wash a special visitor's cat (Star) | 1 special visitor's cat | 100 | Every 8 to 15 min of play |
| 13 | Hire Sam (Helper) | Sam hired | 150 | 1,200 coins, about minute 45 |
| 14 | Claim a Cat Index reward (Index) | any Index milestone claimed | 100 | Half the Common tab is 5 cats, so it is usually ready by now |
| 15 | Fuse three pets (Star) | a fuse done | 150 | Needs three of a pet: day 2 or later |
| 16 | Wash 50 cats (Sponge) | 50 more cats (by hand or by helpers) | 250 | A longer step for the second day |
| 17 | Start the Fourth Tub (Build) | the Fourth Tub started | 300 | 5,000 coins |
| 18 | Start the Garden (Build) | the Garden started | 500 | 6,000 coins, 4 h since issue 2400 (was 25,000, the day 2 reason; the Grooming Room's 8 h is that reason now) |
| after | Wash N cats (Sponge) | N more cats, N = 100, then +50 each time, at most 500 | N × 2 | The chain never runs dry; one line, always something to do |

Steps whose thing is switched off on the server (a build or worker that is not in the game) are skipped, never shown. Steps 1 to 18 pay 2,005 coins in all over about two days, about twice the Third Tub's price, so they help without skipping the pace table. Gameplay owns the chain in the save and the counting; Design-Agent the side panel's look (UI/HUD/QuestTracker) and these numbers.

### 11c. The player path (issue 2182, switch goalPath, off by default)

Derek 2026-12-08: "make sure the goals actually follow the milestones that people would hit along the way". The one list Design, Gameplay and Growth read: what a new player meets, in order, on dev's switches (spaTiers, buildLines, openingBonus, joPrice, specialGoal, playGifts, checkinCard, catHotel on), with the Next goal, the badge and the onboarding_v2 step for each. Times are play time from the pace numbers (about 16 coins a cat early, about 1,600 coins an hour by hand), not timed on a phone.

| # | milestone | about when | Next goal (goalPath) | coins | badge | onboarding_v2 step |
|---|---|---|---|---|---|---|
| 1 | The box, Suds picked up and washed, spa opened | 0:00 to 1:00 | (goal card waits, firstCalm) | | 1 First Wash, 2 Tutorial Done at 2:45 | 1 to 11 |
| 2 | First customer washed: coins and the opening gift up to Jo's 300 | about 1:15 | Wash a cat | 10 | | 12 to 16 |
| 3 | Jo hired | about 1:45 | Hire Jo | 25 | 3 First Helper | 30 helper_hired (see below) |
| 4 | First play gift (2 minutes) | 2:00 | Open a play gift | 20 | | |
| 5 | Bubble Soap (30) | about cat 3 | Buy Bubble Soap | 20 | 4 Five Star Wash comes when it comes | 18 first_tool_bought |
| 6 | Second Tub (60) | about cat 5 | Build the Second Tub | 30 | 5 First Build | 29 first_build_started |
| 7 | Check in card | 3:45 | Claim a check in gift | 20 | | 21, 22 |
| 8 | First special visitor, its crate | 4:00 (within 30 s while it is the goal) | Wash a special visitor's cat | 40 | | 23 to 25 |
| 9 | Crate opened, a pet | after 8 | Open a crate | 50 | 6 First Pet | 26 |
| 10 | The pet beside Jo | after 9 | Give Jo a pet | 40 | | 27 pet_out |
| 11 | Waiting Chairs (200), Wood Counter (300) | about 6 to 10 min | Build the Waiting Chairs, Build the Wood Counter (each done when finished) | 30, 40 | | |
| 12 | More cats, a dirty one, the Cat Index | 10 to 20 min | Wash 5 cats, Wash a dirty cat, Claim a Cat Index reward | 25, 40, 100 | | 19 index_opened |
| 13 | Jo level 2 (200) | about 20 min | Level up Jo | 60 | | |
| 14 | Spa Tier 2 (2,500, 5 min; 30 s with `spaQuick`, issue 4289), needs the Second Tub, Wood Counter and Waiting Chairs | 30 to 60 min | Reach Spa Tier 2 (done when finished) | 150 | 7 Spa Tier 2 | |
| 15 | Third Tub (1,000), a tier 2 build | after 14 | Build the Third Tub (done when finished) | 100 | | |
| 16 | Cat Hotel (1,500, 20 min; 10 s with `hotelQuick`), behind the Third Tub (switch `hotelEarly`, issue 4000: open at Spa Tier 2 alone, so it can come right after 14) | after 15 | Open the Cat Hotel | 200 | 8 Cat Hotel Open | |
| 17 | Sam (1,200) | about 1 to 2 h | Hire Sam | 150 | 9 100 Cats Washed about here | |
| 18 | Three of one pet fused | day 2 or later | Fuse three pets | 150 | | |
| 19 | Return gift, the next day | day 2 | Wash 20 cats | 100 | | |
| 20 | Counter step 2, seats step 2: Spa Tier 3's pieces (issue 2305) | day 2 | Upgrade the Counter, Upgrade the Waiting Seats (each done when finished) | 60, 50 | | |
| 21 | Spa Tier 3 (20,000, 1 h), needs the Third Tub and the pieces in 20 | day 2 or later | Reach Spa Tier 3 (done when finished) | 500 | 10 Spa Tier 3 | |
| 22 | Fourth Tub (5,000), Garden (6,000), tier 3 builds | after 21 | Build the Fourth Tub (done when finished), Start the Garden (skipped where the Garden is not offered: hotelWing parks it on the big and walk-in plots) | 300, 500 | | |
| after | | | Wash N cats for ever (25, +25, at most 100 with guideSmall) | N x 2 | | |

The PATH goals (26) pay 2,810 coins in all over about two days (STEPS paid 2,005), about one Third Tub per day; the extra is the tier ups at 150 and 500, small next to their 2,500 and 20,000. Every goal whose switch is off, or whose build is not offered on the player's plot, is skipped (issue 2305, `GuideRules.available`), so with spaTiers off the tier goals drop out and the rest still reads in order. A tier or tub goal that a later goal needs is done when the build finishes, not when it starts. Not goals, by choice: the town ring, its map, boards and stall (townRing is held off in dev), Winter Bells (an event, held off in dev until its review) and the foam split wash (it is how every wash goes, not a milestone). The bow goal went: a bow is a step of every wash now.

Quests (daily and weekly) are not a path: they count washes, bows, dirty cats, stars, early picks and special visitors, all still in the game, and open at 6:00. The first-time pointer (FirstTaskRules) points at take and tub, still the first steps (the tip went with the tip jar, issue 2311).

onboarding_v2 is left as it is until it has run a week (issue 2061): changing a step once logged means a new name. It lists helper_hired last (30), but with openingBonus Jo is hired at about 1:45, between steps 16 and 17, and Roblox counts the steps before a logged step as done, so v2 reads as if those players reached step 29. onboarding_v3 should follow this table: helper_hired after first_coins, then play gift, first tool, first build, check in, visitor, crate, pet, Spa Tier 2.

### 11d. The Main Quest in 10 steps (issue 4758, switch questTen, not built yet)

Replaces 11c's list once `questTen` is on. The words, the minutes, the coin check and the rule for old saves are in `features/main-quest-ten.md`.

| key | value | why | changed |
|---|---|---|---|
| `quest.ten.pay` | Wash 2 cats 25, Hire Jo 60, Use Bubble Shampoo 50, Build a Second Tub 30, Claim a Daily gift 50, Open a crate 50, Give Jo a pet 60, Get a Market gift 100, Reach Spa Level 2 200, Open the Cat Hotel 200 (825 in all) | From quest 2 to quest 9 a player is never short of coins, even with no wash; no quest pays less than before | 2026-12-27 |
| `quest.ten.end` | one Royal Crate with the last quest's pay | A spare pet for the first expedition from the new hotel | 2026-12-27 |
| `build.SpaTier2` with `spaEarly` (issue 4765) | 250 coins, needs the Second Tub only (was 2,500 and also the Wood Counter and Waiting Chairs) | The one big unlock of the first session, at about 5:30 instead of minute 30 to 60 (issue 4707) | 2026-12-27 |
| `hotel.unlock` with `spaEarly` (issue 4765) | 400 coins (was 1,500) | The last quest is about 3 washes away, not about 30 | 2026-12-27 |

## 12. Check in card

Days played, not days in a row. Missing a day loses nothing.

| key | value | why | changed |
|---|---|---|---|
| `checkin.1` | 50 coins | | 2026-11-25 |
| `checkin.2` | the good crate | "Day 2 the good crate" | 2026-11-25 |
| `checkin.3` | 100 coins | | 2026-11-25 |
| `checkin.4` | Silk bow | Worth 150 | 2026-11-25 |
| `checkin.5` | 200 coins | | 2026-11-25 |
| `checkin.6` | 300 coins | | 2026-11-25 |
| `checkin.7` | a normal crate | Then the card starts again | 2026-11-25 |

### With the switch `checkinPlus` (Derek 2026-11-29: "improve the checkin rewards being the same boring items but make them really good and worth coming back for")

Every day gives something the player can feel in the next few minutes, the card climbs to a big day 7, and each new card is richer than the last. Days played, not days in a row: missing a day still loses nothing, and the card just waits. Odds are shown on every crate tile before it is taken.

| key | value | why | changed |
|---|---|---|---|
| `checkinPlus.1` | 150 coins × week | Day 1 pays for a real buy (a tool or the Second Tub) right away | 2026-11-30 |
| `checkinPlus.2` | the Cute crate (`crate.good` chances) | Kept from the old card: a pet on day 2 is the best early hook | 2026-11-30 |
| `checkinPlus.3` | Lucky Hour: double coins on every cat for 15 minutes of play | Something to use now, not a number. It counts play time only, so it never runs out while away. It stacks with the 2x Coins pass as +100%, never ×4 | 2026-11-30 |
| `checkinPlus.4` | the next bow tier the player does not own (Silk, then Satin, then Golden); when all are owned, coins equal to the Golden's price × 0.25 (500) | A visible upgrade on every cat they wash. The bow slot (`tierSlots`) steps up with it | 2026-11-30 |
| `checkinPlus.5` | 2 normal crates | Two pets to open in a row, so a fuse comes sooner | 2026-11-30 |
| `checkinPlus.6` | 600 coins × week | Pays a good share of the Third Tub (1,000) on the first card | 2026-11-30 |
| `checkinPlus.7` | the Star crate: Rare 70, Epic 25, Legendary 5 (one pet), plus 1,000 coins × week | The big day. Every pet in it is Rare or better, and its chances show on the tile before it is taken. Earned only, never sold, so there is no Robux price on random items | 2026-11-30 |
| `checkinPlus.week` | 1 on the first card, then +0.5 a card up to 2.5 (the fourth card on) | Coming back keeps paying more. Coin days only; crates, the bow and the hour stay as they are | 2026-11-30 |
| `checkinPlus.look` | day 7 is the big tile (with its chance button); days 2 and 7 show their chance buttons; tomorrow's tile glows softly with "Tomorrow" | The player sees what tomorrow brings, which is the reason to return. No timers, no streak to lose | 2026-11-30 |

Server: Gameplay-Engineer (the Star crate kind, the Lucky Hour boost, the week count in the save). Card: Design-Agent.

### With the switch `dailyRich` (issue 4739; Derek 2026-12-27: "promise a really good reward for day 2 and update loot table no need to be stingy")

The list in play since: day 1 a Royal Crate, 2 a sure Epic pet (Dragon), 3 two Royal Crates, 4 two Star Crates, 5 three Royal Crates, 6 three Star Crates, 7 a sure Legendary pet (King) and 2,000 coins × week. The worth of each day and why: `features/checkin-best.md`.

## 13. Notifications (the tip jar is gone)

The tip jar was removed on Derek's word (2026-12-08, issue 2311): `jar.rate` (30 coins an hour per hired worker while away) and `jar.cap` (8 hours) no longer apply. Coins a save still held in its jar are paid once on its next load (`JarRules.leftover`, with a full jar's bonus as a tap paid it).

| key | value | why | changed |
|---|---|---|---|
| `jar.notify` | gone with the jar; a come back notification counts the window cats' tips and what the spa earned instead (issue 2298) | | 2026-12-09 |

## 14. Shop prices (Robux)

| key | value | changed |
|---|---|---|
| `pass.DoubleCoins` | 199 | 2026-11-25 |
| `pass.SecondBuilder` | 299; not sold with switches `builderGone` and `buildInstant` (issue 4735) | 2026-11-25 |
| `builderGone.swap` | the first the owner lacks: Extra Worker, second pet slot, a looks pack on sale, else 2,000 coins | 2026-12-28 |
| `builderGone.finish` | a Finish now receipt that still comes in: 100, 300, 600, 1,200 or 2,000 coins by tier | 2026-12-28 |
| `pass.GoldenSponge` | 99 | 2026-11-25 |
| `pass.Lou` | 249 | 2026-11-25 |
| `pass.SecondPetSlot` | 249 | 2026-11-25 |
| `starterPack` | With switches `builderGone` and `buildInstant` (issue 4735) the Second Builder's place goes to the Extra Worker, at the same price, so every total below stays. 199 for Second pet slot, 3x Coins and Second Builder plus Midas with switch starterTriple (issue 2360): worth 587 at regular prices (249 + 39 + 299), shown in plain words, never struck, no SAVE tag. Before it: 199 for Second pet slot, 2x Coins and Second Builder plus Midas (starter-only Epic pet), worth 598 at regular prices, saves 66%; 72 hours from first join on the server clock, no clock shown, then gone. Was 299, then 199 for Golden Sponge, Second pet slot and 2x Coins | 2026-11-27 |

## 15. The pace number

Cats washed to afford the next purchase. Re-time on the iPhone 12 once dirt levels are in.

| Purchase | Target | Expected with these values |
|---|---|---|
| Sponge level 2 (30) | after 2 cats | The tutorial cats pay about 16 each, so 32 after cat 2 |
| Second Tub (60) | after about 5 cats, about 5:30 | Measured on 6fcbac1 (issue 660): early cats pay about 16 each, Bubble Soap (30) is often bought first |
| Jo (150; 300 with `joPrice`) | after about 15 cats; right after the first customer with `openingBonus` | Modelled 2026-11-26 (issue 841) with the check in, quests and the like reward: at 150 he lands at cat 6 to 10 (4:45 to 7:25); at 300 at cat 10 to 15 (7:25 to 10:45). Re-time on the iPhone 12 |
| Third Tub (1,000) | offered about minute 15, bought in the second session | |

Average early cat (no friends, plain ribbon): base 14.3 across rarities × dirt 1.18 × stars 1.1 (1 to 1.2) + tip 3 + bow 2 ≈ 23.6 coins on paper. Measured 2026-11-26 (Sync, fresh save): about 16, as early stars sit near 1, the tutorial cats are cheap and early dirt is mostly level 1. Plan on 16 for the first ten cats.

## 16. Cat Index milestones

Derek 2026-12-02 (issue 1505): "give permanent bonuses ... and overall index and per section ... obviously change reward milestones when adding more cats". Each milestone is a share of the cats in its group, rounded up, worked out from `CatRules` when the game runs, so adding cats moves them. A milestone pays once per save, and a reward already claimed is kept even if new cats push the count below it. A claim is a tap; nothing opens by itself. Crates here are the earned Cute crate with its chances shown; nothing is bought. Boost kinds and caps are section 10's (`pet.perkKinds`, `perk.caps`).

| key | value | why | changed |
|---|---|---|---|
| `index.tab.half` | half the tab's cats, rounded up: Common 5/9 300 coins, Uncommon 4/7 600 coins, Rare 3/6 a Cute crate, Epic 3/5 1,500 coins, Legendary 2/3 a Cute crate | A reward early in each tab, sized to that tab's pay | 2026-12-03 |
| `index.tab.all` | every cat in the tab, a permanent bonus: Common +5% patience, Uncommon +5% faster wash, Rare +3% rare cats, Epic +5% faster helpers, Legendary +5% tips | Derek's "permanent bonuses to things" | 2026-12-03 |
| `index.total` | 1/3 of all cats (10/30) 1,000 coins; 2/3 (20/30) a Cute crate and 2,000 coins; 5/6 (25/30) permanent +5% tips; all (30/30) permanent +5% rare cats and 5,000 coins | Derek's "big rewards for getting 25/30 and 30/30". Replaces the old 100 coins for all; saves that were paid it keep it and still get these | 2026-12-03 |
| `index.fullTotals` | a full Index gives +10% tips, +8% rare cats, +5% patience, +5% faster wash, +5% faster helpers | Inside `perk.caps`, with room left for pets | 2026-12-03 |

## 17. Bigger steps (issue 1594, switch bigSteps, off by default)

Derek 2026-12-03: "everything should at least be 10% can make it more expensive if needed for balancing". With `bigSteps` on, every bonus the game shows is +10% or more and each tier is a clear jump; prices rise to match. With it off every number above holds, so a flip brings the old ones back. Gameplay changes the rule modules (CatalogueRules, CrateRules, PerkRules, IndexMilestones, WorkerRules) to read these under the switch, in one PR with tests. A bonus is shown as its total ("+20% tips"), never as the step from the tier before.

| key | with bigSteps | was | why |
|---|---|---|---|
| `catalogue.counter` | Wood +10% tips 600 coins 5 min; Painted +20% 3,000 30 min; Marble +30% 12,000 3 h; Gold Marble +40% 40,000 12 h | +2/4/6/8%, 300/1,500/6,000/20,000 | Each tier a real jump; prices doubled for the bigger tips |
| `catalogue.decor` | Potted Plants +10% tips 400 coins 2 min; Bubble Wallpaper +10% tips 1,500 15 min; Chandelier +15% tips 15,000 4 h; Fish Tank heart bars +15% 1,600 8 h; Rug Set looks only, 400 10 min | +1%, +2%, +3% tips; Fish Tank +10% | Decor that pays says so in whole tens; the Rug stays a looks-only buy with no number |
| `catalogue.caps` | tips from builds and decor at most +75% (all of them together, so no buy is swallowed by a cap), heart bars at most +40% | +20%, +30% | A cap under the sum would make a later buy do nothing, which reads as a cheat to a child |
| `catalogue.rinser` | Hand Jug 10% 300 coins 10 s; Hose 15% 1,200 5 min; Rain Shower 20% 4,000 30 min; Spa Jets 30% 12,000 2 h (SPEED_CAP stays 30%) | 5/10/20/30% | Washing must stay a real job (Growth's cap), so only the first tier grows |
| `catalogue.sign` | Wood 10% 1,200 coins 10 min; Neon 20% 6,000 2 h; Gold 30% 22,000 8 h (RARER_CAP 0.3) | 5/10/15%, 800/4,000/15,000 | Customer rarity is not a paid random item; the roll reads the same numbers |
| `catalogue.frontGarden`, `towels`, `groomingRoom`, `cafeCorner`, `sunDeck` | unchanged (15%, 10%, 15%, 10%, 25%) | | Already 10% or more |
| `pet.boost` | Common +10%, Uncommon +15%, Rare +20%, Epic +30%, Legendary +40% (stars ×1.5, ×2 as now) | 5/8/12/16/20% | The tip line every pet shows |
| `pet.perks` | every extra perk at least +10%: Ghost +10% patience; Ooze +10% faster wash; Glitch +10% rare cats; Starcoat +10% patience; Angler +10% rare cats; Nebula +15% patience; Dragon +10% rare cats, +10% faster helpers; Midas +10% rare cats; Blaze +15% rare cats, +15% faster helpers | +3% to +10% | Pictures and numbers a child can compare |
| `pet.perksTrim` | with rarityLadder and petTrim (issue 3873): Common tips only; Uncommon +10% and Rare +15% on one perk; Epic +20% on two; Legendary all four, +30% or more (`PerkRules.TRIM_PERKS`) | all four perks on every pet from Uncommon up | Derek 2026-12-22: 2 to 3 buffs at most below Legendary |
| `perk.caps` | pets and the Index together: rare cats +30%, patience +35%, faster wash +25%, faster helpers +20% | 20/25/20/20% | Room for the bigger perks; helpers stay at 20% for the guard rail |
| `worker.petCap` | +50% | +30% | Bigger pet tips beside a helper still show |
| `worker.levelSpeed` | L2 10% faster, L3 15%, L4 20% (top level); a save at L5 keeps 20% and shows the top. Costs L2 300, L3 900, L4 2,500 | 5% a level to L5 (×0.8) | Fewer, bigger steps; the top speed (×0.8) is the same, so the guard rail does not move for levels |
| `index.tab.all` | Common +10% patience, Uncommon +10% faster wash, Rare +10% rare cats, Epic +10% faster helpers, Legendary +10% tips | +5%, +3% | Every permanent bonus a ten |
| `index.total` | 25/30 permanent +10% tips; 30/30 permanent +10% rare cats and 5,000 coins | +5% each | |
| `index.fullTotals` | +20% tips, +20% rare cats, +10% patience, +10% faster wash, +10% faster helpers | 10/8/5/5/5% | Inside `perk.caps` with room left for pets |
| `tool.levelSpeed` | unchanged (15% a level) | | Already 10% or more |

Guard rail with `bigSteps` (section 7's sum, re-run 2026-12-03): the player washing Common level 2 cats by hand at 2 stars makes about 0.93 coins a second before any bonus, as before. Three top level workers at the new pet cap take 75 × 0.8 = 60 s a cat, or 48 s with +20% faster helpers, and make 3 × (12.5 × 0.37 × 1.5 / 48 s) ≈ 0.43 coins a second: 47% of the bare player (was 39%), and far less once the player's own tips bonuses count, which only apply to hand washed cats. It stays under half, so washing by hand is still the best pay. Prices that rose (counter, decor, sign, rinser, worker levels) are about twice the old ones, in line with the bigger tips, so the pace table in section 15 holds for its first purchases (none of them changed).

## 18. Day events (issue 1576, switch dayEvents, off by default)

Derek 2026-12-03: "add random day events that show the ongoing one with a timer small ish text in top middle of screen ... and then if they click on it, it has a drop down that explains". Every server works the event out from the time alone, so every player sees the same one. Nothing is sold with an event and no event changes a crate's chances: crates are paid random items, and odds that move on a clock would push a child to buy at a "good" time. Words stay calm: no "hurry" or "last chance".

| key | value | why |
|---|---|---|
| `event.schedule` | a 3 h cycle from 00:00 UTC: an event for 2 h, then 1 h with none; 8 events a day | Long enough to notice in one session, gaps so it feels like an event |
| `event.pick` | the cycle's number (whole 3 h blocks since 2026-01-01 00:00 UTC) seeds a fixed shuffle of the set; never the same event twice in a row | The same on every server with no saved state; Gameplay owns the shuffle in a pure rule with tests |
| `event.LuckyDay` | "Lucky Day" (Sparkle): the Rare or better customer share ×2, the roll's other weights scaled so the total stays 100%; the Rare or better share never passes 60%. Wherever customer chances show (the Cat Index's rarity lines), they read the event | Derek's example. Customers are earned, never bought |
| `event.BigTips` | "Big Tips Day" (Coins): +50% tips on cats washed by hand, added after the other tip bonuses and outside their caps | Favours washing by hand, so the guard rail holds |
| `event.QuickWash` | "Quick Wash Day" (Sponge): hand steps 25% quicker, on top of SPEED_CAP for the event only; a level 4 wash at every cap is still about 12 s | A different feel, still a job |
| `event.BowDay` | "Bow Day" (Bow): the bow's coins on each cat ×2 | Uses a choice the player already makes |
| `event.line` | top middle, small: the event's picture, its name and "2h 14m left"; every 6 s it shows "Next: Big Tips Day in 2h 14m" instead; in a gap "Next event in 41m". Under the Roblox top bar, never over the coin pill; it hides while a window is open on a phone held sideways | Derek's "small ish text in top middle", rotating "on and off" |
| `event.drop` | a tap on the line opens a small card under it: the picture, one plain line ("Rare cats come twice as often"), "Ends at 4:00 PM" in the player's own time, and the next event's name; a tap anywhere closes it. It never opens by itself | Derek's drop down; a picture first for young players |
| `event.guardRail` | none of the four helps helpers, so section 7's sum is unchanged; Big Tips Day lifts the bare hand washer from 0.93 to about 1.0 coins a second for 2 h (the tip is about 3 of the 4 extra coins a cat) | Washing by hand stays the best pay |

Gameplay: the shuffle and schedule (a pure rule), the effects on the server, and a replicated attribute with the current event, its end time and the next one. Design-Agent: the line and the drop down (UI/HUD), behind the same switch.

### 18a. Restyle and the short cycle (issue 1736, switches dayTheme and dayCycle, off by default)

Derek 2026-12-04: "the drop down sucks and the banner doesn't relaly fit the theme also move it a little bit more upward and don't have it flash between days have it be like this event for 15 minutes then switch to 5 minutes until next event (don't show what it is so it makes people stay to see) and then switch to next event with a little banner msg showing up for players so they know it started". And (issue 1735, folded in): "dont show this banner when doing wash minigame".

| key | value | why |
|---|---|---|
| `event.themeLine` (dayTheme) | the line wears the HUD buttons' gold with a thick ink edge and ink words; the picture sits on a white round badge. It sits in the middle of Roblox's top bar row (clear of Roblox's own buttons at the left), under it only if the bar is shorter than 44 px. It never swaps to the next event: "Quick Wash Day 12m left". In a gap: "Next event in 4m" with a present picture and no name; the last minute counts seconds ("42s") | Derek's "fit the theme", "move it upward" and "don't flash". The top bar row is empty in the middle and above every notice, so it never covers one |
| `event.themeCard` (dayTheme) | a tap opens a card under the bar: a gold head with the picture on a white badge and the name, the one plain line sized to its words (no empty gap) and "12m left". In a gap: a present, "Surprise event", "A new event starts soon." and "Starts in 4m". A tap anywhere closes it; it never opens by itself | Derek's "the drop down sucks"; the old card kept room for three lines and showed a big gap |
| `event.started` (dayTheme) | when an event starts while the player is in the game: a small gold note under the bar, "[picture] Bow Day started!", for 4 s. Not tappable, never on a join, not while a wash, a window or the More tray is open. Pops in (no pop with reduced motion) | Derek's "little banner msg ... so they know it started"; one note per event, so never a stream of pop-ups |
| `event.wash` | the line, its card and the note hide for the whole wash (while the wash step line or meter shows) and come back after | Derek's "reduce ui when they are working" (1735). Already true on dev since PR 1713; kept with dayTheme |
| `event.schedule` with dayCycle | a 20 min cycle from 00:00 UTC: an event for 15 min, then 5 min with none; 72 events a day. The shuffle stays (each of the four once in every 4 cycles, never twice in a row); EPOCH stays | Derek's numbers. Events now run 75% of the time against 67%, each of the four a quarter of that. The guard rail (`event.guardRail`) is measured while an event runs, so it does not change, and no cap changes |
| `event.surprise` | the next event's name is not sent to the screen during the gap with dayTheme on; nothing is sold with an event, no "don't miss it" or "hurry" words, no countdown sound and no repeated pop-up | Young-audience rule 10: a gentle surprise, not pressure. The gap is 5 min, so nobody waits long |

Gameplay: dayCycle in DayRules (CYCLE_SECONDS 1200 and ON_SECONDS 900 while the switch is on; a block number change at the switch flip is fine, as nothing is saved). Design-Agent: dayTheme (UI/DayBanner, shared/DayViewRules).

## 19. Night of 2026-12-05 specs (each behind its own switch, off by default)

Derek was asleep and said to go with picks; each issue lists the assumptions for his morning recap.

### 19a. Wash score out of 5 (issue 1751, switch fiveStars; Gameplay builds)

| key | value | why |
|---|---|---|
| `score.star1` | the wash is finished | never fewer than 1 star, no "fail" |
| `score.star2` | 30 s or less a hand step on average (was 20, issue 2065, 2026-12-08) | a slow but complete wash still earns it |
| `score.star3` | 18 s or less a step (was 12, issue 2065, 2026-12-08) | a careful new player with the starter tools takes about 13 to 18 s a counted step (slower starter tools and two turns a step, the shake between steps, the pick, and the bath's lather and rinse counted as one step). At 12 and 20 s most full washes on dev scored 1 or 2, so the first minute felt like failing; now a careful wash scores 4 and only star 5 is the chase |
| `score.star4` | picked up with half or more of the heart bar left | rewards looking after waiting cats |
| `score.star5` | stars 2, 3 and 4 earned and 8 s or less a step | target: 1 wash in 8 with starting tools, 1 in 3 with upgraded tools; tune the 8 s first |
| `pay.stars` with fiveStars | x1.0, x1.03, x1.06, x1.1, x1.3 (was x1.0, x1.05, x1.1, x1.2, x1.4; issue 2065, 2026-12-08) | 4 stars is now the usual score and pays x1.1, the old usual (section 7's 2 star x1.1), so the hand wash coin rate stays about 0.93 coins a second and the guard rail holds; 5 stays about a sixth over 4, plus the doubled tip |
| `score.fiveTip` | a 5 star wash doubles that customer's tip | Derek's "good rewards for a 5 star clean" |
| `stars.perCustomer` with fiveStars | the score, 1 to 5; the rarity bonus is its own line, never added into the row of stars | the card always reads N/5 (issue 1750) |
| `pay.starsTutorial` with fiveStars | Suds and the first two customers always get 5/5 | the tutorial teaches, it never grades |

### 19b. Special Index steps and better coin rewards (issue 1743, switch indexSpecial; Gameplay builds)

| key | value | was |
|---|---|---|
| `index.special.half` | half the special cats (3 of 6): a Cute crate and 2,000 coins | none |
| `index.special.all` | all of them: 2 Cute crates and 10,000 coins, no permanent bonus | none |
| `index.tab.half` coins | Common 500, Uncommon 1,000, Epic 3,000 | 300, 600, 1,500 |
| `index.total` coins | 1/3 2,000; 2/3 a Cute crate and 4,000; all 10,000 and its bonus | 1,000; 2,000; 5,000 |

All of it is 22,500 more coins and 3 more free crates, once per save. No save shape change: a step already passed shows as ready to claim.

### 19c. Launch offer card (issue 1807, switch coinOffer; Gameplay builds after Growth's answer)

| key | value | why |
|---|---|---|
| `offer.card` | one small card in the side ad spot: 2x Coins until it is owned, then 3x Coins, then nothing | Derek 2026-12-05 |
| `offer.price` | set on Roblox by the owner (10 Robux for 2x at launch); the regular price is struck beside it only while the live price really is lower | `SaleRules.was`; no price in code |
| `offer.rules` | from the end of the tutorial; steps aside for a wash, the More tray and windows; no timer, no "hurry", nothing opens by itself; a tap asks for Roblox's own purchase prompt | rule 10 |
| `offer.starter` (assumption) | while coinOffer is on, the Starter Pack ad shows in the Shop only | two ads crowd a phone |

### 19d. Client-only looks built by Design-Agent

crateBanner (1738), settingsMain (1754), indexNext (1742), supplyRow (1759), checkinShow (1737) and fuseShow (1760) change no number: the amounts, prices and chances they show are read from the same rules as before.

## 20. Morning of 2026-12-06 specs (each behind its own switch, off by default)

Picks made on the recommended option while the owner was away. The full tables are on the issues.

| key | value | why |
|---|---|---|
| `guide.small` (issue 1746, switch `guideSmall`; Gameplay builds) | wash3 to 2 cats (15 coins), wash10 to 5 (20), bows3 to 2 (20), wash50 to 20 (100); the endless round 25, then +25, most 100, 2 coins a cat | Derek 2026-12-04: smaller numbers "so people feel the progress". No step is added, so a save's place holds |
| `wash.order` (issue 1721, switch `stepOrder`; Gameplay builds) | scrub, soap, rinse, claws, brush, bow, picture | Derek's order; a wet cat is brushed after the rinse |
| `wash.starter` (issue 1721 part B, switch `starterSlow`) | no tool: scrub 2.6 studs a patch, lather 34, brush 10 strokes, two turns a step (33% and 66%); with Bubble Soap or Pro Brush: today's numbers | the first tool is felt. Suds and the first customer keep today's numbers |
| `rarity.chance` with `rareMore` (issue 1721 part C) | Common 50, Uncommon 28, Rare 15, Epic 5.5, Legendary 1.5 | "rarer cats should be more common". Not a bought chance, so no shown odds move |
| `rarity.steps` with `rareSteps` (issue 1721 part D) | Epic never dirt level 1 (L2 30, L3 40, L4 30); Legendary L3 40, L4 60; a perfume spritz step (about 2 s hold) for Epic, Legendary and special cats | rarer cats "take longer/have more steps" |
| `PerfumeBeatRules` with `perfumeBeat` (issue 4730) | 5 circles, 0.9 s apart, the first after 2 s, once "So fluffy!" is gone (2.6 s the first time); Perfect within 0.15 s, Good within 0.35 s and worth half; bonus up to 20% of the wash's own coins, at least 1 for any hit; 80% of the best score wins back 1 missed star of clock, bolt or heart | Derek: "like a mini rhythm game (and have it effect stars/bonus pay)" |
| `build.RugSet` with `bigSteps` (issue 1715) | heart bars last 10% longer; `BIG_PATIENCE_CAP` 0.4 to 0.5 so the buy is not swallowed | no build only looks nice; the decor lines drop "Looks nice," with bigSteps on |

## 21. Specs of 2026-12-06, later (each behind its own switch, off by default)

The one-page specs are in `features/`. Nothing here changes pay, a price or a chance.

### 21a. Pick the tool from the side table (issue 1752, switch `pickTool`, needs `bowTable` and `washScreen`; Gameplay builds; `features/pick-tool.md`)

| key | value | why |
|---|---|---|
| `pick.shown` | up to 3 tools, from this cat's own wash: the right one and up to two others | the table (`CleanACat_Prop_BowTable`) has three stands, and three is a real choice a small child can scan |
| `pick.ring` | the bows' yellow ring, 1.5 tool widths, 1.1 s pulse (`BowTableRules.RING`, `RING_PULSE`); others 30% see-through | one cue the player already knows from the bow step |
| `pick.hop` | 0.2 s to the hand | inside the 0.12 to 0.3 s range for small moves (`ui-review`) |
| `pick.wiggle` | 0.25 s, 8 degrees, on a tap on another tool | "not this one" with no fail |
| `pick.hintAfter` | 4 s with no tap, then the guiding paw points; from the start on Suds's first step | long enough to try alone, short enough not to be stuck |
| `pick.allowance` | 1.5 s off each hand step's time for the score (`FiveStarRules`), never below zero | a pick takes about 1 s; a flat number cannot be faked by a client. The star times (20, 12 and 8 s a step) do not move |
| `pick.tap` | the bow's tap box (1.2 by 1.4 studs), never under 44 real px on touch, 36 with a mouse | `ui-review` section 3 |
| `pick.row` | fallback row: 60 design px a tool (45 real px at the smallest scale), 12 apart, bottom centre | when the table is off, missing or out of view; the tool tray is hidden (`autoTool`) |

### 21b. A face and a gem over each waiting cat (issue 1724, switch `rarityMark`, needs `counterLine` and `counterCards`; Gameplay builds; `features/rarity-mark.md`)

| key | value | why |
|---|---|---|
| `mark.face` | 40 px, never under 36: the cat's portrait at its dirt level, a 3 px ring in the rarity's colour | tells muddy cats apart; the dirty portrait does not give away the clean coat |
| `mark.gem` | 28 px, never under 24, on the face's lower right corner; colour from `Kit.RARITY`, Special with its gold rim | the same colours as the chance lists and the Index |
| `mark.shape` | Common dot, Uncommon leaf, Rare diamond, Epic star, Legendary crown, Special sparkle | reads without colour and without words |
| `mark.width` | about 50 px for the whole tag | the 84 px card collided with its neighbours (`counterSlim`) |
| `mark.far` | hidden beyond 32 studs (`CounterCardRules.FAR`), during a wash and for a carried cat | the same rule as the heart bar |
| `mark.pulse` | Rare and better: once on arrival, to 1.15 times and back in 0.3 s; none with Reduced Motion | a good cat is noticed with no pop-up and no sound |

## 22. Cosmetics collection bonus (issue 2191, switch `collectionBonus`, off by default; `CollectionRules.luau`)

Derek, 2026-12-08: cosmetics are looks only; owning many of them gives a permanent bonus, as the Cat Index does.

| key | value | why |
|---|---|---|
| `collection.perk` | luck (`rarer`: a share of customer rolls moved one rarity up) | the reference's "every skin you own: + luck"; coins and tips stay out so the economy's guard rails (section 7) do not move |
| `collection.each` | +0.4% for every cosmetic that counts | a few tenths of a percent each, so one item is a small step and a full set is felt |
| `collection.milestones` | +1% at 3 owned, +1% at 7, +2% at 12 | permanent steps like the Index's; worked out from the count, so nothing to claim and no save change |
| `collection.cap` | +10% at most by itself (14 items today give 9.6%) | the Index's full luck (8%, 20% with bigSteps) plus 10% stays inside the `rarer` cap (20%, 30%); `PerkRules.total` still caps pets, Index and collection together |
| `collection.counts` | Winter Bells outfits and spa looks (10), CatPass free track outfits and looks (4 in season 1) | nothing anyone can pay Robux for: the paid track's outfits, looks and gold frame are looks only, so luck is never sold; Jingle is a pet |
| `collection.items` | no item has a buff of its own while the switch is on | the old Winter Bells buffs (`ChristmasRules.buffs`) come back only if the switch is turned off |

## 23. Specs of 2026-12-08 (each behind its own switch, off by default)

### 23a. Helpers window tabs (issue 2214, switch `helperTabs`, needs `helpersWindow` and `workers`; the Your tub tab needs `tubLook`; UI builds; `features/helper-tabs.md`)

No new economy number: prices, times, tiers and bonuses are the Tub look line's (`BuildRules` `TubLook1` to `4`, `CatalogueRules.PERKS`, `BuildLineRules`).

| key | value | why |
|---|---|---|
| `helperTabs.tabs` | Helpers, Your tub, in that order; the window always opens on Helpers | the helpers stay the first thing seen; a predictable start for small kids |
| `helperTabs.strip` | tall screens: a row 52 design px tall, never under 44 real px, 10 apart. Short phones: inside the title band, which grows from 50 to 60 design px | three helper rows must still fit under the coin pill on a small phone (issue 873) |
| `helperTabs.cards` | five across (Tin, Wood, Porcelain, Marble, Gold), 10 apart, picture 96 by 78 (76 by 60 short), not pressable | the whole path in one look; one button does the buying |
| `helperTabs.button` | one, at least 360 by 60 design px, state from the next step's `BuildViewRules` row | cannot disagree with the Build window |
| `helperTabs.dot` | on the Your tub tab when the next step is `buy`, not `short` and not `busy`; no new HUD mark | the Build window's dot rule, and no extra nagging on the HUD |
| `helperTabs.robux` | none: no Finish now and no pass offer in this window | keeps Robux prices out of a window seen in the first minutes |

## 24. Special pay and rarity mix (issue 2620, switch `payBalance`, off by default; `CatRules.BALANCED_PAY`, `CatRules.MIX_TIERS`)

Derek, 2026-12-09: "special cats give way too much money ... a normal cat ... like 200 and then special just boom 2k and everything else feels useless tune it down a bit maybe change the rates so there is more variety of rarity cats". The switch wins over `rareMore` for the chances; stars, dirt chances, tier thresholds and every price stay as they are.

| Key | With payBalance | Before | Reason |
|---|---|---|---|
| `pay.base` and `pay.tip` | Common 10 + 2, Uncommon 15 + 3, Rare 24 + 5, Epic 35 + 7, Legendary 50 + 10, Special 55 + 11 | 10 + 2, 15 + 3, 25 + 5, 40 + 8, 80 + 15, 120 + 20 | A special is always dirt level 4 (x2): its line was about 19x an average Common's (260 vs 13.8), about 10x on the card once the flat parts (bow, built stations) are in. Now about 9x on the line and about 5x on the card, and about 1.2x a Legendary |
| `rarity.chance` tier 1 (0 stars) | Common 36, Uncommon 30, Rare 20, Epic 9, Legendary 5 | rareMore 48.5, 28, 15, 5.5, 3 | Common or Uncommon 66 in 100, was 76.5; a Rare or better 1 in 2.9, was 1 in 4.3 |
| `rarity.chance` tier 2 (15 stars x scale) | 31, 30, 22, 11, 6 | 42.5, 30, 17, 7, 3.5 | |
| `rarity.chance` tier 3 (40 stars x scale) | 25, 30, 25, 13, 7 | 35.5, 31, 20, 9, 4.5 | Common or Uncommon 55 in 100 |

Average wash line plus tip per rarity (base x average dirt pay + tip, rareSteps dirt on): Common 13.8 (same), Uncommon 22.0 (same), Rare 38.0 (39.4), Epic 63.5 (72.6), Legendary 102.0 (162.2), Special 121 (260).

Economy check (no passes, events or supplies; 13.6 flat coins a card from bow and builds, the figure that makes today's special read 10x): the average customer pays 30.0 at tier 1 and 34.9 at tier 3 (was 27.6 and 33.4), because more rare cats come. An 11.5 minute stretch (about 34 customers and one special visitor) pays about 1,616 coins at tier 1 (was 1,674, 3.5% less) and 1,785 at tier 3 (was 1,872, 4.6% less). Upgrade prices and the early pace table hold; the Common based worker guard rail (section 7) does not move. Workers earn a little less on Rare and rarer cats, so their share of the player's pay only goes down.

Odds: customer rarity is earned, never bought, so this is not a paid random item, but the chance board, the Cat Index rarity lines and the queue all read the tier number the server sets, so with the switch on they show the new numbers exactly as rolled.

## 25. Cosmetic Crate (issue 4742, switch `cosmeticCrates`, off by default; Gameplay builds in 4743; `features/cosmetic-crate.md`)

| key | value | why |
|---|---|---|
| `cosmetic.chance` | Rare 70, Epic 24, Legendary 6 (7, 4 and 2 looks: 10%, 6% and 3% each) | adds to 100; whole numbers a child can compare |
| `cosmetic.repeat` | never a look already owned; a finished rarity pays Rare 1,000, Epic 2,000, Legendary 5,000 coins | never under 100 bells' worth at the event's end (1,000 coins) |
| `cosmetic.luck` | the 20th crate in a row with no Legendary gives one | the Snow Globe's own promise |
| `cosmetic.daily` | 1 at the third daily quest, 1 at the 20 minute play gift | about 2.98 a day in all for an active player, 1.39 on a short day |
| `cosmetic.week` | 1 on Daily card days 6 and 7, 2 for all weekly quests | on top of what those give |
| `cosmetic.townGift` | 10%, taken from "150 coins" (32 to 22) | the table still adds to 100 |
| `cosmetic.once` | Main Quest 2, Trophies tiers 3, 8, 13 and 18, free Cat Pass 8 this season | a quick start on the set |
| `crate.bubble.pets` | Bubble Crate gains Flurry, Mitten, Pom, Tassel, Frost, Sleet, Icicle, Jingle, Snowball; rarity chances stay 42, 28, 18, 9, 3 | event pets come from a normal crate |
| `bells.swap` | 100 bells, 1 free roll or 25 shards = 1 crate, at most 40; the rest 10 coins a bell | one globe roll's price |

## 26. The cat on the bed (issue 5185, switch `bedCat`, off by default; `BedCatRules.luau`)

Derek, 2026-12-29: cats the player has cleaned can take Suds's place on the cat bed "and they give bonuses". The size is the thread's pick: small beside a pet's line, larger for a rarer cat.

| Row | Value | Why |
|---|---|---|
| `bed.perk` | one perk per cat, in turn by its place in its rarity's full list: tips, patience, faster wash, rare cats, faster helpers | every rarity has a cat for each kind of bonus, so a player picks what they like |
| `bed.share` | Common 2%, Uncommon 3%, Rare 4%, Epic 6%, Legendary and Special 8%; Suds none | an Uncommon pet gives 10% and an Epic 20%, so the bed never decides the economy; one cat at a time, under the caps pets and the Index share |
| `bed.opens` | once the ten Main Quests are done | nothing new in a first session |
