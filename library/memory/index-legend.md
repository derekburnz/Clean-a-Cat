---
name: index-legend
description: Index rarity legend and card popout (issue 3284, switch indexLegend): Derek's call, design, traps
---
- Derek 2026-12-16 8:45 AM ET (phone picture of the Index): replace the detail box on the right with a little legend of the sections (common/uncommon/rare); a tap jumps the left list to that section. A tapped cat opens a pop out with its details, closed by a tap anywhere outside it and/or an X. (His words allow a popout over the Index window, an exception to "no pop-up over a full-screen menu".)
- Issue 3284 (ui), switch indexLegend (off by default, needs indexTabs and indexOneList), client only. Pictures: shared folder work/3284-index-legend/.
- Design (a thread's picks, not yet Derek's call): legend buttons wear the block header's colour with name over count; one column where they fit, else two (phone) or three (705 x 338), so no section hides; the block in view has the ink edge and the Cats goal pill follows it. Popout sits in the window's layer above the card with its own dim; closing it leaves the Index open; it never opens by itself. Gamepad: A on a legend button selects the block's first card; B closes the popout first (own ContextAction at High + 20, bound only while open; GamepadNav's B is High + 10).
- Code: UI/IndexTabs.luau, shared/IndexLegendRules.luau. Window.luau and GamepadNav.luau untouched.
- Status 2026-12-16: PR 3449 merged (also indexQuick lag fix and indexClaimSeen), issue 3284 closed, all three switches turned on in dev by the publish run. Nothing left to build; only Derek's dev check and a real controller check.
- Not checked in a real client: gamepad selection moves and B (cloud gate has no controller).
- Traps: a full-screen dim button bigger than the screen fails the gate as offscreen; copy Window's way (a 1.5 times Frame shade holding a button of 1/1.5 scale). Kit.shrinkToFit in a narrow legend cell cut "Uncommon" with "..."; size such words in design px with IndexTabs fitSize. uigate `--scene` takes scene names (comma list), not the scene file's name. A background prepush --full needs the background timeout set to two hours; the default cut it off at 10 minutes of my own setting.
