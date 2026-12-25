# Quests, rewards and the Index on live 118 (2026-12-25)

Issue 4455. Live 118's commit with live's exact switches, then main of tonight with dev's switches. The real server code ran in the cloud with a test player; every count and coin was compared with a second, independent sum. No Studio, no real phone.

## Result
Every reward is paid, and paid once. No quest, award, cat or pet is stuck or impossible. Three small faults in what the screen says, none that costs a player anything, fixed on dev behind switches and not in live 118.

| Fault | Issue | Switch |
|---|---|---|
| On Lucky Day the Index still shows the everyday chance (Rare 27.9% where the door rolls 31%). While the winter event runs it says Snow pets are "Not from crates" | 4464 | `indexOdds` |
| The goal card ends at "Main Quest 26 / 27": the Garden quest can never come, as the big plots have no Garden | 4465 | `questCount` |
| Claim all says a reward once however many came (six Royal Crates read as three). An award that gives a crate never names it | 4466 | `claimWords` |

## What was checked
- **Main Quests after 19**: in order, with a leave and rejoin at each quest and at each waiting Claim, and with more washes before the tap. Same list and pay on live and dev. Claim tapped four times pays once a quest.
- **Random play**, 244 washes on live and dev with 5 rejoins and claims in between: daily quests, weekly quests, award counts, Index stamps and coins match the second sum after every wash. The recap's lines add up to the coins paid.
- **Quests over ten days and three weeks**, with washes handed straight to the quest book and a rejoin halfway through each day: every quest can be finished, pays once, and the weekly crate comes once a week.
- **Index**: every one of the 96 cats comes up at every star level, every total is right, a goal opens at its number and pays its shown reward once, four taps or Claim all alike. The bonuses for good reach the wash, the door, the helpers and the tips. Every pet counted has a source now.
- **Recap picks**: read in the code only. A face is a waiting cat's place and kind, and if the line moved the same kind is looked for before the front cat is taken.

## For a balance pass, not changed
- "Reach Spa Level 3" (quest 25) is a one hour timer.
- The weekly "Wash 10 cats at dirt level 4" takes 90 to 160 hand washes, by star level: one to two hours of washing.
- All 12 Legendary cats took 600 to 3,500 customers, by star level, in one run of the rolls for each level.
- Pompom comes from CatPass season 1 only. When the season ends on January 6 the Index still counts it for players without it.
- An Awards row says "+ crate" for a gold crate too. With `claimWords` the claim names it.

## How it was run
Scripts and a README: project shared folder `work/4455-quests-index/`, on the harness of issue 4426.
