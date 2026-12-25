# 4471: tonight's fixes together, how to run it again

Built on work/4456-outages (mp.mjs, shims.patch) and the scripts of work/4426, 4436 and 4446. Copy those first, apply 4456's shims.patch in a throwaway worktree, run `npm ci` in tools/cloudcheck, then lay these files over them.

- mplib.luau: the shared helpers plus flip mode. `flip=5` turns one of the 41 new switches at random about every 5 seconds while players are in; `vf` prints each; `nokeep` leaves leaveKeep and saveSlow alone. The list of keys is in the file: change it for a new batch.
- np.luau: a player who follows the goal card. min= visits= gap= (hours away) wash= seed= topup old noclaim flip= dump
- save_mid.lua: a save from live 118's code at goal 23 of 27, made by np.luau with `dump`. Not a real player's.
- mp.mjs: env SAVEF=<file> gives the script that save.
- one.sh "root|script|args|OFF|REAL|name|savefile": one run into /tmp/runs/<name>.txt. Edit the paths.
- g.sh "name|profile|scenes file|HOLD": UI gate scenes with dev's switches less HOLD. Needs one line in uigate.mjs devSwitches() that adds HOLD's keys to `held`, and for large text a profile in uigate-checks.mjs DEVSTATE_PROFILES with textSize 'Largest'. Keep a run to about 9 scenes: 88 at once ran out of 25 minutes.
- old.luau (REAL, with save_mid.lua): that save with each field taken away in turn. Its last case, a save with only coins, needs `a:open()` before it can wash: not a fault.
- b1.luau: 4456 script with returnGift = true in the test saves, so crates add up.
