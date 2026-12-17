---
name: preroll-ads
description: Roblox pre-roll video ads (Dec 2026): Feb 15 2027 join fix deadline, issue 3470
---

Found 2026-12-16 from Derek's Instagram reel (issue 3469, PR 3471, notes in Clean-a-Cat library/areas/growth/transcripts-2026-12-16/).

- Roblox plays a skippable video ad on mobile while free games load (from 2026-12-15, no opt out). Creators get 70%. First reports mid January 2027, first payouts about January 25.
- Server sees PlayerAdded during the ad. Fix: start join things only when player.Presence == Enum.PlayerPresence.Connected. Studio test: Player Emulator, Show Preroll Ad.
- Roblox deadline: February 15, 2027, when ads start in games that still need the fix.
- Our fix: issue 3470 (gameplay, switch adHold, launch-blocker): opening, JoinedAt stamp, playtime gifts, playtime board, LeaveTrack session timer.
- Built 2026-12-16 in PR 3472: shared/AdHold.luau (waiting, onConnected; 180 s cap; Presence read untyped since the pinned luau-lsp types lack it). Also holds heart bars, save playSeconds, Telemetry session, funnel stuck timers, restart toast, loading screen at 100. Join and loaded funnel events still log at load on purpose (ad drop visible).
- Growth to-do mid January: read pre-roll earnings in Creator Analytics.
