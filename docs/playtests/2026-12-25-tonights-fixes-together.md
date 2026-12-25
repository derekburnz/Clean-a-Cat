# Tonight's fixes checked together, 2026-12-25

Issue 4471. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio. The fixes of this night (PRs 4367 to 4469) were each reviewed alone. This run plays them as one game on main `29f31130`, with all 41 switches that are newer than live 118, then with switches off, and with switches turned while players are in game. The same play on live 118's code (`90546232`) is the comparison. Live was not touched by this check.

## Summary

- No two fixes clash on the server, in a save or in a timer. Nothing that works in live 118 was found broken.
- One bug found, dev only, for players with Roblox's largest text: issue 4479. Its fix (PR 4487) is inside `bigTextMenus`. A live push of `29f31130` carries that switch without the fix: words still fit better than in 118.
- The order in the push plan (issue 4427) stands. The one rule that matters: `saveSlow` goes on before or with `leaveKeep`, never `leaveKeep` alone.

## The bug

| Issue | What was wrong | Two things that met |
|---|---|---|
| 4479 | "Common" in the Cat Index stayed wider than its button on the smallest phone with the largest text | `bigTextMenus` fits words to their box and looks at most four times. A window that pops open changes the box on every frame, so all four looks were spent before it stood still |

## Played on the real server code

| What | How | Result |
|---|---|---|
| A new player by the goal card, 25 minutes | dev beside live 118, same random numbers | same goals at the same times, same coins and rewards at the end. Only the count reads 26 where live says 27, as `questCount` means it to |
| A new player over four visits, nine hours apart | dev beside live 118 | same goals, coins and stars |
| A mid game player: a save made by live 118's code at goal 23, four visits | dev beside live 118 | loads, reaches the last goal, nothing lost. Coins at the end 3% apart |
| The same save after 40 days away | dev | loads, nothing lost |
| Old saves: that save with each of its 69 fields missing, one at a time, and one with only the first six | dev, real save code | all load, keep coins, pets and builds, wash a cat and are stored right |
| The same players with a switch turned about every five seconds | 4 runs | nobody stuck, nobody lost anything, the goal never got stuck |
| Six players doing random things | all on, five switches off alone, all turned at random | no kick |
| Washes with takes, give ups and helpers | same | with `washOwn` off the old star fault comes back (issue 4428), nothing else |
| Pets and crates, 176 opened | same | clean |
| Builds, second builder, rejoins | same | clean |
| Purchases while Roblox fails, 171 | all on and turned at random | each given once |
| Leaving and coming back while saves fail | 23 runs, about 190 joins | nothing lost while `leaveKeep` stays on, whatever else is turned. With it off the old fault comes back (issue 4460) |

The switch list of the live push Derek asked for this morning (`stashMore`, `stashBack` and `soundTidy` off, the rest on) was also run as one game: a new player, six players at random and eight leaves and returns in an outage. Clean. `firstSure` was on there, as on dev; live has it off.

## Drawn on screen

- 62 screens at 667 x 375 with the largest text, all new switches on and then all off: the bug above, and with the switches off the old fault `bigTextMenus` was made for.
- The longest "rewards are yours" pop up (`claimWords`) at the largest text: shorter than before. With eleven different rewards at once "Tap to close" ends 6 px under the screen; it was 18 px. Left alone, any tap closes it.
- 21 switches with something on screen turned off one at a time, their own and their neighbours' scenes at 667 x 375 at the normal text size: only `tinyPhone`'s own check notices, as it should. The earlier check (issue 4384) did the six controller switches, `bigTextHud`, `bigTextMenus`, `fillOnce` and `menuTidy` the same way.
- The join check with all on, all off and three groups off, the finish check with all on and with `stashMore` and `stashBack` off, the memory check and the customer line check with moving poses: all pass.

## Seen and left alone

- With `soundTidy` music waits at most 20 seconds for the player's own settings, and in a Roblox outage a save may take up to two minutes. A player who muted the music can hear it for that time. Live 118 always starts it at once, so this is still better.
- The server's words for a build that needs another one which only waits for its tap say "Build the Rug Set first" and not "Tap the Rug Set". The row is locked in the window, so players do not reach those words. Live 118 has it too.

## Not checked

- Real devices, Studio and real players.
- Two switches off at the same time, apart from random play.
- Screens with one switch off at sizes other than 667 x 375.

## Run it again

The test tools and how to use them are in the project's shared folder, `work/4471-tonights-fixes-together/`.
