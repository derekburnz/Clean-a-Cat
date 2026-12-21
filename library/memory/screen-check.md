---
name: screen-check
description: Quick per-PR screen check prepush --screens (issue 3702, PR 3709): how it picks, timings, traps
---
- Derek 2026-12-20 OK'd a faster per-PR screen check ("rest are good"). Issue 3702, PR 3709. UI, effects and customer motion PRs run `prepush.sh --screens` in place of `--full`; full gate stays nightly and live.
- tools/cloudcheck/uigate-pick.mjs: scenes from the diff (scene files > switch keys on changed lines > UI module names, window stems like ShopWindow -> "Shop", non-generic UI.<fn> callers) + smoke Shop, Pets, Settings, Quests. Cap 20 (--max), --add, --dry. Gate files or Window/Kit/HUD/init changes print WIDE (sample only).
- Timings on a 4 core 16 GB cloud box: setup ~105 s for 18 sizes, ~19 s per extra scene; 20 scenes 7.8 min.
- Trap: all 18 sizes at once OOMs (each ~1 GB); picker passes --jobs = cores.
- Trap: a picked subset is a new scene order, so order leaks show as false fails (PR 3693 replay: PetsShortCrateBig taps, TabRowStillPop at ipadminidev). The picker rebuilds each failing size+scene alone (with its file's earlier scenes); gone alone = "order note", not a fail.
- uigate.mjs --names lists scenes with files (983 on 2026-12-21); a --scene name that is no scene now errors.
