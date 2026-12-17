---
name: owner-tools
description: Owner mode and spectate in Settings (issues 3385, 3386, PR 3403): design, limits
---
Derek 2026-12-16: owner-only Settings rows. Switches ownerMode, ownerSpectate (off by default).
- Owner found on server (creator or creating group's owner; any player in Studio). State in DataStore CleanACat_OwnerMode_v1 (key userId), not the save.
- Owner mode On: all passes but Lou for session (never saved) plus free Finish now (BuildService.onFinish). Off: normal player, no passes, no test grants. Applies at next join.
- Spectate: dropdown of players, bar Prev/Next/Exit (UI/SpectateBar, Controllers/SpectateController). Server hides and anchors his avatar, RequestStreamAroundAsync every 2 s.
- Untested in Studio (Studio stop). Test: second account on dev.
- Trap: UIStroke on a TextLabel outlines the letters; put the border on a Frame.
