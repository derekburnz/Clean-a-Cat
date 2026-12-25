# Playing the real game in the cloud

Test tools from the overnight checks of 2026-12-25, moved here from the old project's shared folder (issue 4663). They run the game's real server code, and in part the real client, with pretend players, a pretend save store and no Roblox. Each folder's README says how to run it and which words in its output to ignore. The reports they made are in `docs/playtests/2026-12-25-*.md`, which still call these folders `work/<number>-<name>/`.

Use them for a check no gate does: play at random for hours of game time, lose the save store, rejoin a day later. For a normal pull request the gates in `games/clean-a-cat/tools/cloudcheck/` are enough.

| Folder | What it plays |
|---|---|
| `4407-playing-together` | Several players on one server, washing, leaving, handing over a plot. **The base: read this one first** |
| `4426-core-systems` | Washing, pets and crates at random against a second sum. The base most later folders build on |
| `4436-building-hotel-expeditions` | Building, hotel rooms, expeditions and looks |
| `4446-coming-back` | Rejoining hours or days later, other time zones, phone messages |
| `4455-quests-index` | Quests, rewards and the Index |
| `4456-outages` | The real save code while Roblox's stores fail |
| `4427-live-update` | Joins and old saves across a live update; needs `4456-outages` |
| `4471-tonights-fixes-together` | Many new switches flipped at random while players play; needs `4456-outages` |
| `4483-minutes-one-to-three` | A new player's first minutes, with pictures |
| `4412-controller-keyboard` | Every gate scene with a pretend controller |
| `4353-menus-every-device` | Every menu drawn with real pictures at each device size, and three checks that measure words and gaps |

## Rules
- Work in a throwaway `git worktree`. Never commit a patch from here into the game's own files.
- The patches were made on main or live of 2026-12-25 and will need a hand on a newer main: try `git apply --3way`.
- Paths in the scripts are fixed (`/home/user/mp`, `/tmp/...`). Change them at the top of each.
- "Copy from `work/<number>`" in a README means the folder of that number here.
- The saves here are made up by the scripts, never a real player's.
