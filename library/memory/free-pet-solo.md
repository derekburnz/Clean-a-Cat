---
name: free-pet-solo
description: Free pet stand shows only the group gift crate, no tabs (issue 3765, freePetSolo)
---
- Derek 2026-12-21 9:46 AM ET: "when at the free pet section only show them the join group for pet crate that way they don't get distracted and actually join group" (screenshot of the Free cat tab with Gift crate and Royal Crate side by side).
- Reading taken: one gift at a time everywhere the free pet card shows (FreePetViewRules.gifts with SOLO_FLAG): group gift crate until taken, then the playtime Royal Crate alone (its only way in, so it can't be hidden), the last one once all taken. Like ask footer hidden until all taken.
- From the stand's ring only (GiftCardController.open) the Gift window opens with no Rewards tab row: WindowTabs.solo(window), ended by the window closing or another window opening. From the Rewards window the Free cat tab keeps its tabs.
- Gate scenes: tools/cloudcheck/uigate-scenes/FreePetSolo.luau (fails if a tab row shows). Spec's `all` excludes freePetSolo so the two card tests stand.
