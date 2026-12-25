---
name: looks-owned
description: Looks window: no worn looks line, only owned looks (issues 3920, 3921, PR 3965)
---
- Derek 2026-12-22: "i said to remove this area from looks juts adds bloat" (the "Santa hat +1  4 / 11" line) and "remove being able to see locked (not owned) styles from the looks area". Replaces the status line and chips of looksEasy; Spa decor had both already (spaDecorTab, decorOwned).
- Built, client only: looksBare (no line), looksOwned (tilesOf with looksOwned; no All/Mine chips; none owned: CatPass picture note). Luck bar at the top ("5 / 7 looks") kept: thread's pick, Derek has not said.
- Trap: one row of owned looks after a tall Pets tab left a blank band at ipadminidev; the pick check called it an order note but it was real. Fix: grid attribute RoomFill.MOST_ATTR lets the Looks grid grow to 1.8 (RoomFillRules.FEW_ZOOM), others stay 1.5.
- Trap: --devstate pins every switch on, h.flag(key, false) does nothing there; scenes must read LiveFlags.isOn.
- uigate.mjs takes several scenes as one comma list (--scene A,B); repeated --scene keeps only the last.
