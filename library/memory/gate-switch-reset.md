---
name: gate-switch-reset
description: UI gate switch restore after each scene file and the old list (issue 3822, PR 3832)
---
- Issue 3822 (tools, 2026-12-21): Review-QA kept sending PRs back (3749, 3799, 3817, 3821) for scene files with no switch close. The harness already restored switches per scene file since issue 2855 (uigate.mjs saveSwitches/leaveFile), so the vault "should" line was the real problem.
- PR 3832: uigate-scenes.luau's own scene list now counts as one file (switches put back before the first scene file). A probe run found ~50 old-list scenes leaving a switch on (crateShop, settingsGrid, catPass, hotelRooms, passWear...) that every scene file then saw. Old-list scenes still share switches in order: many chain on each other (HotelCards on, HotelCardsPetsPlain off), so per-scene restore there would break them.
- Vault line is now a **note**: no close needed for switches, never send a PR back for one. uigate-switch-test.mjs runs SettingsGrid first to prove the old-list restore.
- Probe method: temp patch in uigate.mjs diffing LiveFlag_ attributes before open and after close per scene, run `--profile desktop --scene <old list names>` (~10 min for 461 scenes).
