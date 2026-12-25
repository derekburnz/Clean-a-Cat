---
name: tab-words
description: Words on window tabs (tabWords), Upgrades named Build (buildName), Decor in Buildings (decorInBuild), PR 3968
---
- Derek 2026-12-22, three asks on the Upgrades window: "can put quick text with these tabs inside upgrades menu" (issue 3922, also closes 3883); "maybe change upgrade icon/menu to be "build"" (3939); "maybe add the decor section into buildings its too plain to have its own section" (3940). One PR, 3968, three switches.
- Cause of the missing words, measured in Studio by Sync: MenuFrame's HomeX (the title's left place) held the centred place 367. A layout signal inside Window.fit centres the title before MenuFrame.home reads it back, so the tab row started mid bar with no room for words.
- Fix (tabWords): Window.fit passes its own left to MenuFrame.home; WindowTabs starts the row beside the Badge, tries tighter pills before dropping words, and lays the row again (max 8 per open) when its measures change.
- buildName picture: TabBuildings house plus Build hammer drawn together (Icons drawBuildHouse), no upload.
- Traps: the cloud gate never showed the bug by itself; scenes TabWordsTitleMiddle and TabWordsHomeKept force it. A Build group scene outside dev's switch state needs spaSupplies and shopOnly on or there is no tab row and the scene checks nothing. A scene with hudQuick on needs windowFit, windowClear, windowCentre too (else closecoins at smallphone). table.freeze on a typed table fails the strict check.
- Not checked in Studio after the fix (as of the PR).
- Follow-up issue 3982, PR 3985 (merged 2026-12-22): HudReady went red on main at dev sizes because the Build button's two pictures were not in PreloadRules.HUD_FIRST. A new or changed HUD button picture must be listed there, and a PR that changes one should run HudReady at a dev size (the screen check's 20 scene cap left it out).
- Follow-up issue 3989, PR 3990: Build scenes failed emptyspace at ipadminidev and fire7dev when run without a scene before them that sets build rows (Build then shows its "All caught up!" note). Fix: RoomFill.note's picture is 0.75 of the room, at most 460 (was 0.7 and 380), and the scenes set their own rows. Run a new scene alone as well as in a group: leftover rows hid this in PR 3968's checks.
