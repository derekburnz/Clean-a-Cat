# Later play, the next days and the Winter Bells end on live 118

2026-12-25, issue 4380. Everything after the first ten minutes (those are issue 4349), in live 118's code and switches. Cloud only: a bot played the real server code with a fake Roblox around it, and the real client code was run across the dates. Not seen on a phone or in Studio, and no real purchase was made.

## Result

Later play holds up: there is always a next thing to buy, income never runs away and nothing breaks when a player comes back, crosses midnight or skips days. Winter Bells ends cleanly on the server. Four bugs, three of them tied to a date. Nothing breaks on live before Jan 3.

## Dates to know (live is frozen on 118)

| When (ET) | What happens on live 118 |
|---|---|
| Jan 3, 7 PM | Winter Bells and the launch sale end. Bells, free rolls and waiting presents turn into coins once, on the next join. Struck prices go for anyone who joins after. An open Shop keeps its sale tags (4389). |
| Jan 4 | The regular Robux prices must be set by hand (store-setup, dev then live). Servers already running keep the old numbers on their buttons until they empty (4396); Roblox's own sheet shows the true price. |
| Jan 6, 7 PM | CatPass season 1 ends and there is no season 2. The button goes, unclaimed rewards are paid by themselves, and the Index calls every owned look "???" (4388). Nothing leaves the save. |

## Bugs

| Issue | What a player sees |
|---|---|
| 4388 | From Jan 6 the Index's Cosmetics tab forgets every outfit and spa look owned |
| 4389 | "80% off" stays in a Shop that was open when the sale ended |
| 4390 | The 60 minute play gift says "Good crate!" for the Royal Crate |
| 4396 | A running server shows the old Robux price after a price change |

## What works

- Event end: in game across the end, joining later, 40 days later, leftover bells, rolls and presents, a new player after the end. Paid once, never twice.
- A new day: quests, play gifts, check in and the bells gift reset at the right midnight, in game and between visits. A second visit on one day gives no second check in. Skipping 3 or 40 days loses nothing, and away coins stop at 24 hours.
- Expeditions finish while the player is away. Pets, helpers, crates and the Index kept paying through a two week run with no server error.

## Earning against prices (report only, nothing changed)

A steady player, about 21 washes in 15 minutes.

| Run | Next buys |
|---|---|
| 3 hours in one go | Every 1 to 5 minutes for 35 minutes, then about 10 minutes around minute 45 and 70, 17 at minute 91, 24 at 115, 27 at 142 |
| 45 minutes, then 40 minutes a day for two weeks | One or two buys at once on nearly every return (3,753 to 7,824 away coins), then one wait of 15 to 40 minutes. Days 8 to 12 often give one buy in a whole visit |
| Every coin pass (4x), 2 hours then 30 minutes | Pay a wash 458 to 884 against 105 to 160. Every tool and helper level 7 in about 2 hours 20 minutes, waits up to 20 minutes by then. No runaway |

What is left after two weeks is helper levels 8 to 10 (50,000 to 150,000 coins each) and the last builds, so nobody runs out.

Three soft spots, with my pick for each:

1. The goal card ends after about 2.5 hours, or on the third day, while many buys remain. Pick: a goal card for the next thing to save for. That is a new feature, so it waits for a design issue.
2. "Reach Spa Level 3" sits 44 minutes on a build timer while the only builder is busy. Pick: offer the next goal beside it while the timer runs.
3. Waits grow from 10 to 27 minutes between minute 90 and 145. Pick: leave prices alone until real players' numbers show a drop there.
