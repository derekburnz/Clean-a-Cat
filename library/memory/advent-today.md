---
name: advent-today
description: Advent only today's door claimable, Eastern date (issue 3802, adventToday, PR 3811)
---
- Derek 2026-12-21 10:07 AM ET: "don't let users claim previous days for advent just their current day".
- Cause: adventTwoDays keeps each door open two UTC days, so yesterday's door stayed claimable.
- Switch adventToday (off by default, wins over adventTwoDays): door d open Dec d 00:00 ET (05:00 UTC) to Dec d+1 00:00 ET. AdventRules.Span = boolean | "eastern", AdventRules.span(long, today); server AdventService and client AdventController both read it.
- Thread's pick: Eastern date, not the player's clock (a client time zone can be faked). Star door lasts all Christmas Eve ET.
- Turning it on mid event makes unopened yesterday doors missed, as asked.
- Trap: luau-lsp widens "eastern" to string; type the literal (local x: Span = "eastern").
