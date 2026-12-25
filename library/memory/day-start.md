---
name: day-start
description: Quick top banner when a new day event starts (issue 3948, switch dayStart)
---
- Derek 2026-12-22 10:15 AM ET: "a little quick banner middle top of screen when new event starts ... not 2 annoying but noticable".
- Cause it was missed: the old "started!" note was small bare words for 4 s and ran out unseen during a wash or an open window.
- Design (thread's picks): UI/DayStart, white pill, picture on sky blue, "Lucky Day started!" plus a few words, 5 s, one soft chime (visitorChime), no taps. Stands in the top bar row in the event line's place. Waits for wash, recap, window or reward card, 3 minutes at most.
- Not covered: the weekend liveEvents rows under the coins have no start banner.
- Trap: `uigate.mjs --profile <wrong name>` passes while checking nothing (there is no desktopdev); names from `--gated --list`.
