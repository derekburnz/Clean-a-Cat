---
name: pass-keep
description: CatPass laggy on open a 3rd time (issue 3601, passKeep, PR 3615): real causes, fix, gate traps
---
- Derek 2026-12-19 7:50 PM ET: "battlepass is a little laggy and loads in slowly when opened". Third repeat after passOpenFast (3376) and passOpenSmooth (3520); both were ON in dev and live (flags.yml show, 2026-12-20).
- Causes: every open and claim destroyed and rebuilt all 30 columns; and windowBig's fillCheck re-measured the tile grow on every open and it wandered (iPad mini gate: 52, 44, 36, then 52 again next open), each step a full rebuild.
- Fix (switch passKeep, PR 3615): columns built while shut (prebuild), kept by key (shared/CatPassKeepRules), only changed columns rebuilt, grow measured once per ViewportSize (grownFor).
- Still possible: first ever open per screen size grows the tiles once (one rebuild). If Derek reports lag again, look there.
- Gate traps: scene PassKeep compares instances by identity; scene names debug via _G string in the error text (print/warn not shown). PassOpenSmooth scene now returns when LiveFlag_passKeep attribute is on (devstate pins it on).
- Method row "Keep a window built" in library/_shared/tools.md for other windows (crates 3584).
