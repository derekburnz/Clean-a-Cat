# A new player's first ten minutes, live 118

Issue 4349. Asked by Derek on the night the ads started: use the night for checks that need no PC. Checked in the cloud on the exact build live runs (version 118, `90546232`) with the switches live has on. No live server joined, nothing on live changed.

## Answer

A new player can get from joining to the Cat Hotel with no dead end. Nothing found stops play, loses coins or loses progress. Three faults cost a new player time or clarity. All three are fixed on dev, each behind its own switch.

| Issue | What a new player meets | Fix |
|---|---|---|
| 4370 | After a quest is finished inside a menu (buying shampoo, Bubble Soap, the waiting chairs) the menu stays open and hides the card, so its Claim is not seen | switch `claimClose`, PR 4375 |
| 4377 | On "Buy Bubble Shampoo", closing the Supplies menu before buying loses the arrow | switch `tabArrow`, PR 4399 |
| 4379 | On a controller nothing shows how to reach a quest's Claim | switch `padClaim`, PR 4399 |

## How it was checked

- **Server.** The real server code played by a script, goals 1 to 19, with a wash taking 8, 12, 15, 20, 25 and 35 seconds.
- **Out of order.** Coins spent on other things first, gifts, check in, crates, pets and builds taken before their quest, and Claim never tapped.
- **Leaving.** 34 moments: box not opened, kitten in arms, in the tub, half scrubbed, between cats and every quest both current and ready. Then a rejoin with that save.
- **Whole game.** Client and server together, goals 1 to 18: read the card, press Go, follow the arrow, act, claim.
- **Screens.** 23 first session scenes with all switches at PC (1280 x 720) and TV size, no finding. Three new scenes for the shampoo goals at phone and iPad mini size too; the rest of the phone and tablet sizes passed in the full check of this same commit.

## `shampooEarly`, looked at hardest

- The top up to 360 coins works, and buying then using the shampoo completes both goals. Shampoo made ready in the middle of a wash still counts, and an unused pack is not spent.
- A player who spends the top up on something else needs about 110 seconds of washing to earn it back. Go leads to the next cat meanwhile. Buying Bubble Soap before hiring Jo costs about 140 seconds. Both recover.
- The two arrow and menu faults above (4370, 4377) both sit on this goal, so they are the ones most new players could meet.

## Pace

A slow player reaches the Wood Counter goal at about 5:15 and finishes it at about 7:40. Opening the Cat Hotel (1,500 coins) is the longest wait of the start: 4 to 7 minutes of washing. That is balance, not a fault, and was left alone.

## Seen and left alone

- The play gift, check in, Index and crate goals also leave their own window open when done. The player has a reason to stay there (more gifts, the new cat), and the card is back once it closes.
- "Find your gift" works outside the Winter Bells dates too: its gift is the player's own.
- A player who never taps Claim keeps being paid for washes. The quests wait and go on after the first tap.

## Not checked

- A real phone, tablet, console or controller: feel, frame rate, Roblox's own button pictures and stick.
- The look of the 3D world, sounds and animation, which need Studio.
- Real purchases, badges and Roblox notifications.
