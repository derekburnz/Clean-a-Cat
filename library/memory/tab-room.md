---
name: tab-room
description: Advent card in the notch at notchdev (issue 3474, switch tabRoom, PR 3477): cause, fix, gate traps
---
- Issue 3474 (ui), PR 3477, switch tabRoom (off, client only, UI/Window groupWidth). Pictures: shared folder work/3474-advent-notch/.
- Cause: Advent is a tab of the Daily group; tabRowWide gives the group the widest asked width. CheckinCard fits at setup while hidden, and Window.wide read the hidden layer as the whole screen (844 px, notch strips included), so Daily asked 1061 design px and Advent (asks 640) drew at 1061. Not an AdventCard width bug: changing AdventCard's own width did nothing.
- Fix: groupWidth caps the shared width at the open window's layer width (room / screenScale), never under its own width.
- Trap: capping at layer less BIG_SIDE (64) broke TabRowStillPets at notchdev: Pets asks the whole layer (1000), Looks then got 936 and the tab row moved. Cap at the layer itself.
- Trap: the gate shim reads a hidden layer's AbsoluteSize as the whole screen on notchdev (844 not 750). Any width read from a hidden window is suspect there.
- The PR merged PR 3473's branch (it added the five notchdev Advent baseline keys, dropped here).
