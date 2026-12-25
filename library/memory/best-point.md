---
name: best-point
description: First-time arrow beside Equip Best in the Pets window (issue 4168, bestPoint, PR 4230)
---
- Derek 2026-12-23 8:52 PM ET, from his phone in a bug run: "also add a context tutorial after they finish up with opening crates to just point at equip best next time they open pet menu".
- Switch bestPoint (off by default). The thread's picks: the existing yellow guide arrow (UI/GuideArrow, placed by ArrowRoom) beside Equip Best while the Pets tab is open, no crate is left to open, a press would move a pet, Hints are on and no other caller holds the arrow. No dim, nothing opens by itself. The first press of Equip Best ends it for good; until then it comes back on each open.
- The press is kept as the mark "equipBest" in BubbleRules.MARKS (like moreTray), sent with the existing ReportBubbleSeen: no new remote, no save schema change. The server keeps marks only with sudsBubble on. An old server ignores the id, so the arrow can show once more.
- Code: shared/EquipPointRules, client/Controllers/EquipPointController (checks every 0.2 s, never takes or clears another caller's arrow), PetsWindow.bestTarget. Gate scenes uigate-scenes/BestPoint.luau.
- Traps met: the gate's shim hangs on Remotes.event(...):FireServer, so anything after it in a handler never runs there: move the arrow first, then fire. Jo's first pet slot is "Jo1", not "Jo" (CrateViewRules.slotRows). Dev-state gate sizes pin switches on, so a "switch off" check only runs at plain sizes. prepush --screens took 30 minutes here (quick set 10, screens 20).
- Not logged as a funnel step (would need a server event). Pictures: shared folder work/4168-best-point/. Not seen in Studio or on dev as of 2026-12-23.
