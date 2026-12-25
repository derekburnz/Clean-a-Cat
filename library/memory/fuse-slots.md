---
name: fuse-slots
description: Pet slots left empty after fusing (issue 3919, fuseSlots, PR 3945)
---
- Derek 2026-12-22: "sometimes when fusing it bugs out slots", a helper's box empty.
- Cause from code: a tile's Fuse sent the slotted twins first, using up pets in slots even with spares in the pen; nothing refilled the slot. Fuse all preferred spares but also never refilled.
- Fix (switch fuseSlots, shared/FuseSlotRules): spares first; server puts the best pen pet in each slot a fuse emptied. Slots empty before the fuse stay empty on purpose.
- Slots emptied by an older fuse are not repaired by themselves: Equip Best or a pet tap fills them (tested in rules only). A slot that refuses a pet was NOT reproduced; if Derek reports that, look again.
