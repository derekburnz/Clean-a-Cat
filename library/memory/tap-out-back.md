---
name: tap-out-back
description: Tap outside a child window goes back one step, as the X does (issue 4140, tapOutBack, PR 4154)
---
- Derek 2026-12-23 5:53 PM ET: "if someone clicks off a menu inside store menu (instead of x clicks off screen) it should go back one screen to store like x does". This replaces the windowBack rule (issue 2733) that a tap outside closes everything.
- Switch tapOutBack (needs windowBack and tapOutClose): Window.luau's dim tap marks ClosedByDim on the layer, UI/init's back handler counts it (WindowBackRules.oneStep). Thread's reading: runs for every child in WindowBackRules.PARENTS, not only the Shop's, so X, B and a tap outside agree.
- A pass's "i" info card is not a Window: it is a layer in the Shop's holder (ShopWindow drawInfo). With the switch on its dim holds a DimTap button that closes only the card, and a Sink button behind the card (kept at the card's size) stops taps on the card reaching it, because a Frame lets a tap through to a button below.
- Gate scenes TapOutBack.luau (fail with the switch off). A new child window gets the behaviour by adding itself to WindowBackRules.PARENTS; a popup drawn inside a window needs its own dim button.
- Trap: prepush --screens took 35 minutes here (Window.luau reaches every scene, the screen check alone 22.6 min). Foreground waits time out at 10 minutes; wait again, never start a second run.
