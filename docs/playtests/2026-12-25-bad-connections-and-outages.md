# Bad connections and Roblox outages (2026-12-25)

Issue 4456. Live 118's commit with live's switches, then main with dev's switches. The real server code and the real save code ran in the cloud against a pretend save store that was made to fail. Nothing touched the live game or a real save. No Studio, no real phone.

## Result
No purchase is lost or paid twice and no save is ever destroyed. Four faults, all only while Roblox itself is slow or down (the third also in the first seconds of a new server). None is in live 118 as fixed.

| Fault | Issue | Fix |
|---|---|---|
| Leave while saves fail and come straight back to the same server: what was earned since the last save is gone (7,777 coins became 2,015) | 4460 | switch `leaveKeep` |
| Saves down at the join: the loading screen left after 30 seconds and the player stood in a game where nothing works, with no message and no end | 4461 | switch `saveSlow` |
| The first player of a new server can load before the live switches are read. Coins earned while away and the come back crate, both worked out once at the join, were lost | 4462 | no switch, see below |
| A game pass check that failed at the join was never tried again, so a pass just bought on the game's page did not count for the whole visit | 4463 | switch `passRetry` |

4462 cannot have a switch: it is about the moment before the switches are known. A join now waits for them (nothing when they are already in, about as long as the read when not, 20 seconds at most), and a server whose first read failed asks again every 3 seconds, not once a minute. Undo is a revert.

## Before and after
| Test | Before | After |
|---|---|---|
| Leave and rejoin the same server, 60 times under random outages | came back with less 10 times | 0 times |
| Washes, crates, builds and expeditions, leaving at any moment, 12 joins a run | 2 of 2 runs lost pets, coins or crews | 5 runs, nothing lost |
| Saves down for good | waits for ever | sent off with "Your cats are safe" after a little over 2 minutes |
| Switches 4 seconds late | 763 coins and a crate lost | all there |
| Pass checks failing for 45 seconds | 0 of 7 passes for the whole visit | 7 of 7 within two minutes |

## What was checked and is fine
- **Purchases:** over 600 with the store failing at random, players leaving, receipts sent again and twice at once. Every one was granted exactly once.
- **Shutdown while saves fail:** the save still lands when the store is back within the time Roblox gives a closing server.
- **Saves back after 90 seconds:** the waiting player is let in within 3 seconds with the right save.
- **Slow replies:** six quick taps on a pet with 1, 3 and 6 seconds of lag give six pets and one roll each.
- **By reading only:** the wash report is sent again when no answer comes and never counts twice, take and place are asked again, pictures and sounds that do not load never hold the game, prices are asked again every minute, and the crate shop hides when Roblox cannot say whether a player may buy.

## Left as it is
- A closing server has 30 seconds. If saves fail for longer than that, what was earned since the last save (at most about 5 minutes) is lost. Roblox gives no way around it.
- A player who goes to another server during an outage can still get the older save: the two servers cannot talk while the store is down.
- On a new server that cannot read its switches the loading screen does not show (its own switch is unread too), but the player is still sent off with the message after 2 minutes.

## How it was run
Scripts and a README: project shared folder `work/4456-outages/`. They build on the harness of issue 4426.
