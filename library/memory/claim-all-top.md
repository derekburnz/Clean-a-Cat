---
name: claim-all-top
description: Index Claim all at the top right, not its own row (issue 3597, claimAllTop, PR 3611)
---
- Derek 2026-12-19 7:51 PM ET: "add claim all to top right of index instead of in its own row". Vault line added (menus-and-windows: a Claim all sits top right beside the tabs).
- Switch claimAllTop (needs claimAll, claimAllMiddle). UI/ClaimAllButton.drawTop + topWidth (measured; red count inline); IndexTabs top row order 3, goals take the rest. Thread's pick: the goal pill drops its own Claim beside the Claim all (on A06 its words ran under it).
- Gate traps: dev state pins every new switch on, so ClaimAllMiddleIndex skips its check when UIGatePin_claimAllTop is set. On small screens tapH is about 77 design px, so a fixed button width overflowed: size from tapH.
- Old non-tabbed CatIndex.luau not changed.
