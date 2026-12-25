---
name: supply-count-by-use
description: Supplies window count beside the Use button (issue 4203, switch supplyCountByUse)
---
Derek 2026-12-23 9:29 PM ET, from his phone in a bug run: "put the amount of supplys beside use".
- Reading taken: in the Supplies window (Shop or Build tab "Supplies") each row's held count "x7" stands right beside its Use button. Before it stood after the item's name (issue 2398), a picture's width away from Use.
- The wash has no Use control: a supply is readied in the Supplies window and used by the next wash. So only the list changed. If Derek meant a count on the wash screen, that is a new piece (a chip of what is in use), not a move.
- Build: switch supplyCountByUse (off by default, client only). UI/SupplyWindow redraw gives the count one column as wide as the widest count shown (SupplyViewRules.widestCount, times 1.2 for device text), after Use when supplyRow has Use at the left edge, before Use otherwise. Gate scenes SupplyCountByUse and SupplyCountByUseFull (x99 on every row) fail when the count is more than 14 px from Use, not level with it, on the picture or out of column.
- Pictures: shared folder work/4203-supply-count/.
