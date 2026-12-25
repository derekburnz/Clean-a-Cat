---
name: right-words
description: Wrong words from the bug run (issue 3890, rightWords, PR 3949): picks
---
- Issue 3890, PR 3949 (2026-12-22). Switch rightWords: spa bar "Spa Level 1 → 2" (thread's pick, the rows' own step style).
- No switch: crate shelf check in days read from CheckinRules.rewards ("Check in days 1 and 6"); sale words say Jan 3 like Winter Bells. The end moment stays Jan 4 00:00 UTC, never extended.
- The issue's free Snow Globe roll tap is done by rollNow (PR 3943, booth-keep.md), which drops the ask on every bell and free roll.
- Server fact: an x1 roll takes bells when no free roll is left (EventGachaService onRoll), so a tap on a stale "Free" button can spend bells.
