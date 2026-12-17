---
name: sleep-still
description: Sleep Z's on carried or hidden crate cats (issue 3279, switch sleepStill, PR 3357): causes, limits
---

Derek 2026-12-16 (phone test): "cats shouldnt show z's in crate of customer walking and its also floating Z's".

Causes found in code only (not seen in Studio):
- The crate cat has Idle = "carrier" from the moment the customer is drawn (FigureService carrierFor, Spa/LineFigure), so it can sleep on the walk in.
- CounterCrate hides the real crate and its cat by Transparency once the cat is on the counter. The hidden cat still idles and sleeps, and a BillboardGui ignores part Transparency: Z's in the air by the customer's hand.

Fix: switch sleepStill (off by default, client only). CatMotion zStill: no Z's while the cat's Body is hidden or moves faster than 1 stud a second, dropped at once, back 1.2 s after it rests. Rules in Effects/SleepZ (moving, hidden, calm).

Open: Derek has not yet checked it on dev. If Z's still float with the switch on, the next guess is the Z box offset over a 0.7 scale crate cat (AlwaysOnTop draws it above the crate roof); ask Sync-Agent for Studio numbers first.

Trap: cloud prepush.sh --full hung past 60 minutes on the UI gate again (2026-12-16); quick set used.
