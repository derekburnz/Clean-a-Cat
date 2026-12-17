---
name: live-drift-checks
description: QA checks for things right on dev but missing on live (ids, grants, strings); run before or after a live push
---

From the QA pass of 2026-12-13 (issue 3046, report docs/playtests/2026-12-13-new-player-path-live.md once merged). Code reads and the UI gate cannot see these; each is a compare of a dev artifact with its live twin.

- Live switch state: read the newest flags.yml run with ACTION compare (job log, public): it lists switches on in dev and not live. `gh api repos/derekburnz/Clean-a-Cat/actions/jobs/<job>/logs`.
- Picture and sound Use permission: live needs its own grant. Since PR 3053 every live publish grants (job live-asset-permissions). Check by hand: ids at the last live grant commit against the live build, `git grep -hoE "rbxassetid://[0-9]+" <sha> -- src ../../assets/clean-a-cat/rbx | sort -u` and comm. Found 25 ungranted on 2026-12-13 (issue 3051, fixed).
- Notification strings: NotifyRules.MESSAGE_IDS, HOTEL_MESSAGE_IDS, COMEBACK_MESSAGE_IDS are "" for live (and away_coins "" on dev too) as of 2026-12-13; no notify-key run on live. The bell on a build's pill promised a message live cannot send (issue 3052; switch bellReal in PR 3054 hides it until the server can send). Live key and strings need Derek's word.
- Emoji stand-ins: an icon name with no id in Icons.IMAGES draws its STAND_INS emoji. Twelve on 2026-12-13 (issue 3050): Finish, Clock, Bolt, Hotel, ThankYouHeart, GachaShard, Bell, Drop, TownPinFeedback, Pencil, Skip, Shuffle.
- Ids per experience: Products.IDS_BY_GAME, Passes, AllPassesRules, Badges (0 means hidden or not awarded, safe). Codes and the street board are per experience DataStores (codes.yml, board.yml runs).
- Gate with live state: locally make devSwitches() in uigate.mjs skip the switches live lacks, run --sizes phonedev,smallphonedev (about 60 min for two sizes on a 4 core cloud box, slower if another run shares it). Passed 2026-12-13. Kill a gate run's child node processes too (pkill on the parent leaves them).
- Christmas HUD in the gate (issue 3058, PR 3070): hold line dropped; in dev state Scenes.close keeps the event on. The coin-pill bells never draw while hudDeclutter is on (by design); the plain HUD's only bell count is the "+N" side chip, gated by scenes BellPop, BellPopGoal. Full 6 dev sizes passed 2026-12-13 (78 min wall on 4 cores). Run a gate in the background with timeout 7200000; the default limit kills it near 60 min with an empty log.
- bellReal (PR 3054, merged) is off on live until Derek says so; while off, live still shows the bell.
- Trap: a cloud thread's local origin/main can be hours stale; `git fetch origin main` before branching or comparing.
