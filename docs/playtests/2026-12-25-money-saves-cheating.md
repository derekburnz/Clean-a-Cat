# Purchases, saves and cheating check, 2026-12-25

Issue 4348. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio: every finding comes from a code path or a test. Code read: main `937e3737`, the same source as live 118. Nothing was bought, no player save was read and live was not touched.

## Summary

- Three bugs found, all fixed on dev. None lets a player get Robux items free, and none loses a purchase unless the player resets their save.
- No way found to be charged and not given, given twice, or to lose a save by leaving, hopping servers or a shutdown.
- No client call found that gives free coins or items without the server's own checks, apart from the Market kit bug below.
- The odds shown are the list the server rolls from.

| Issue | What was wrong | Fix |
|---|---|---|
| 4356 | Reset save says things bought with Robux stay, but lost the Thank You record, saved Finish now credits and the CatPass paid track's pet | PR 4368: they stay |
| 4357 | A Market supply kit could pay back more coins than it cost when supplies were full | what does not fit is paid back at its share of the price, and a kit with no room at all is refused |
| 4369 | Reset save lost unopened crates bought with Robux: the save did not tell them from earned ones | bought crates are counted from now on and stay |

## What was read

| Area | What was looked for | Result |
|---|---|---|
| Robux products (`PurchaseService`) | paid twice, paid and not given, leaving mid purchase, a product with its switch off | fine: a receipt is granted once and only told to Roblox as granted after the save is confirmed; otherwise Roblox sends it again |
| Game passes, Every Pass, Starter Pack, looks packs | owned already, bought twice, contents shown against given | fine |
| CatPass paid track, Finish now, Thank You, crate shop | paid at a season's end, saved credits, daily cap | fine |
| Prices and sale words | old price shown only when the live price is lower, savings never guessed | fine |
| Odds: crates, snow globe, Decor Crate, expeditions, sure wins | shown list against rolled list, sure win counts, paid random items limited by Roblox's policy info | fine |
| Saves (`DataService`, `SaveSchema`) | failed load, a newer save on an old server, two servers at once, shutdown, unknown fields | fine: a failed load kicks and never writes an empty save |
| Every remote a client can call | type checks, ownership, distance, rate limits, coins or items for nothing | fine but for 4357 |
| Reset save | what the card promises against what stays | 4356, 4369 |

## Small things left alone

- A player's time zone is told to the server once. Told after the first daily reward it can allow one early day, once per save. Not worth a change.
- When the check for a like, a group or a friend fails on Roblox's side, the player waits for the next visit. Nothing is lost.
- After a reset, pets from opened crates go with the other cats, also when the crate was bought with Robux. The card says cats go.
- Saves reset before these fixes are not repaired, and crates bought before 4369 are not counted: the save never held that.

## Not checked

- A real purchase, a real server hop and a real shutdown: these need Studio or a live server.
- Roblox's own prices and product settings on the store page.
- Robux snow globe rolls: the products are not made, so only the code was read.
