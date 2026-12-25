# Lag, memory and join speed, checked in the cloud (2026-12-24)

Issue #4352. Asked by the owner for one night of checks with the PC off. "Measured" means a tool ran the game's own code or a real Roblox server; "read" means found in the code only. Nothing here was run on a phone.

## What was found
| Found | How | What came of it |
|---|---|---|
| Every phone held 52,569 parts in ReplicatedStorage, twice the 26,500 of 2026-12-01. About 27,700 of them were models no phone draws, or cats most players never meet | Measured: street count of dev publish 51683995810 | #4354, switch `stashMore`, PR 4371 |
| A cat brought out for one customer stayed on every phone until the server closed: about 98,000 parts after an hour of six busy players, 105,000 after three | Measured: `stashcheck.mjs` with both switches off | #4355, switch `stashBack`, PR 4371: 51,000 and 57,000 |
| The first player of a new server could be sent all 110,000 parts, because the models left only after the switches were read | Read | PR 4371 moves them before that |
| No controller starts on the phone before everything in ReplicatedStorage has arrived (`LiveFlags` waits for `game:IsLoaded()`), so held parts are also join time | Read | The two fixes above shorten it. Seconds not measured |

## After the fix, in a real server
Dev publish 51723070954 (the first one that started with both switches on), measured on Roblox's server with no player:

| Held by every phone in ReplicatedStorage | Before (51721469122) | After |
|---|---|---|
| Parts | 52,569 | 28,222 (46 percent fewer) |
| Instances | 64,227 | 35,854 |
| Cat models | 167 | 97 |

The publish before it (51721469122) had the same models and the switches still off, so the drop comes from the switches. The server started with 0 errors and the street count stayed at 7,904 parts. The cloud check reads 24,859 for a fresh server; use the real server's number. The numbers after one and three hours come from the cloud check only.

## What was checked and is fine
- Parts drawn: 7,904 in the workspace with six customers, inside the 8,000 budget (measured, same publish). No lights, no particle emitters, no loose parts.
- Menus: 14 cases opened, closed and redrawn 20 times each, nothing keeps growing (measured, `leakcheck.mjs`).
- Work each frame: the loops for cats, customers, counter cards, prompts and the hotel stop early when idle or far away (read).
- Per player: every table a server service keeps is cleared when the player leaves (read, with a script over all services).
- Server loops: once a second or slower, except helpers at friends' tubs, visits, counter mats and town gifts (0.1 to 0.25 s, small). Values are sent only when they change (read).
- Sounds: a fixed set of voices per sound, one song at a time, the old one destroyed after its fade (read).
- Pictures: 903 of the 980 picture files in `assets/` are 512 by 512; the 18 at 1,024 or more are full screens, store art and two town icons (measured on the files). The memory they take can only be read on a device.
- Handlers that look at every part added to the world: about 20, nearly all leave at the first line. Winter effects and the wash screen queue a small task per part; small, left alone (read).
- Leaderboards: eight reads in one burst every two minutes. In a server with nobody in it Roblox warns that two had to queue; with players the limit is higher (measured warning, reason read).

## Only a real phone can say
1. Client memory at the start and after 20 minutes (Developer Console, F9, Memory).
2. Frame time on the town square with six spas and customers. The street count's estimate is 197,572 triangles in the worst view, just under our own interim flag of 200,000. Runs before 51723070954 printed 268,776 because they added 71,204 for the wide backdrop, which no phone draws while the town ring stands; with `stashMore` on it is no longer in Assets, so it is not counted.
3. The join: the `JoinTimes:` line in the F9 console, before and after PR 4371.

## The town stands, one step more
The town square's stands, boards and their snow were also placed by the server only: issue #4393, PR 4403, same switch. Dev publish 51730628015 reads 24,624 parts and 32,014 instances (measured), 53 percent fewer parts than before the night. The street still counts 7,904 parts and the workspace 9,353 instances, the same as before, so every stand stands. 0 errors at the start.

The jointed townsfolk (about 560 parts) are a fallback for the flat ones and are drawn by the phone if a flat one is missing, so they stay.
