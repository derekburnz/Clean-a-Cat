# Playing with other players on live 118, 2026-12-25

Issue 4407. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio. Ads now put several strangers in one server, so this looks at what happens with more than one player. The real server code of live 118 (`90546232`) ran with live's switches and two to seven fake players; the screen side was checked by reading. Live was not touched and no live server was joined.

## Summary

- One bug found: a spa closed to visitors still let strangers in (issue 4410). Fixed on dev behind the switch `closedAll` (PR 4415). Not in live 118.
- No way found for one player to get, block or lose another player's cats, coins or gifts.
- No two players ever shared a plot, and a plot was clean again for the next owner every time.

| Issue | What was wrong | Fix |
|---|---|---|
| 4410 | With "Visitors can come in" off, only the middle front of the room put a visitor outside. They could stay at the tub, the seats, the back half and the Cat Hotel | the whole room and the hotel behind it are closed |

## Run with fake players

| What | Result |
|---|---|
| Two players wash side by side | both paid the same, nothing meant for one reached the other |
| Five to seven players, 5 to 6 minutes, six random runs: washing, building, crates, stall, friend washes, leaving at random moments, joining again after 0 to 10 seconds | no shared plot, nothing left behind in any plot, no server error from the game |
| The same on current dev (`92b04c1e`) with dev's switches, two runs | same result |
| A seventh player joins a full town | waits 5 seconds for a plot, then is sent off with "This town is full. Please join again to get your own spa." |
| A rich spa's owner leaves and the next player takes the plot | the plot is back to its empty state |
| Two friends ask to help at one tub in the same moment | the first helps, the second hears "Someone is already helping here" |
| The owner washes while a friend helps | both washes pay |
| The owner leaves in the middle of a friend's help, a new player takes the plot | the help stops with a message, the new owner starts clean |
| Three players stand on one town gift | exactly one gets it |
| A visitor likes a closed spa and travels to it on the map | both work from the pavement |

## Read in the code

- This part was read, not run: a real client beside three playing players is too slow in the cloud.
- Prompts, arrows, menus, pop ups and wash sounds are made on each player's own device for their own spa. The one leak, hearing other players' helpers, is already fixed in PR 4404.
- The wash screen hides other players, their name tags and their cats, also when they walk up to the tub.
- Every stand on the square (Market, Event Booth, advent, free pet, boards) keeps its stock and claims per player, so two people never compete there. Town gifts are the only shared thing.
- Names on signs, boards and rare find messages are Roblox display names, which Roblox filters. Helper names typed by players go through Roblox's text filter on the server. Feedback text is filtered too and is never shown on a sign.
- Private servers run the same code with the same six plots; nothing in the game treats them differently.
- Players bump into each other as in any Roblox game. A stranger can stand in the 8 stud doorway, but there is room to pass, and they cannot use or take anything inside.

## Needs real players in Studio

- Two devices: turn visitors off and walk the second player to the tub, the back wall and the hotel (switch `closedAll`).
- A stranger pushing the owner at the tub or in the doorway while a cat is carried by auto walk.
- How another player's carried cat, pets and builder look and sound from close by.

## How to run it again

The fake player harness is in the shared folder, `work/4407-playing-together/`, with a README. It is scratch and not part of the game.
