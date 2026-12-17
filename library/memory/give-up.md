---
name: give-up
description: Give up button during washes (issue 3363, switch giveUp, PR 3378): design, limits, traps
---
- Derek 2026-12-16 ~9:48 AM ET: "small give up button in bottom left corner of the screen when washing ... make the cat go back to owner in waiting area".
- Built: GiveUpRules, UI/HUD/GiveUpButton (two taps, "Sure?" gold for 4 s), RequestGiveUp in SpaService.onGiveUp (cat goes to CarryCat "door", SpaRules.restart, CatGaveUp to the client, ScrubController.onCatGaveUp clears the tub). Needs customerCarry.
- A thread's picks (not Derek's calls): heart bar and wash clock not reset; never the kitten, strays or tutorial cats; on touch the button stands right of the thumbstick zone (x 208), not the very corner.
- Gate scene GiveUp passed at all 18 gated sizes alone; full gate not run. Not tried in Studio.
- Go-live: dev try on phone, PC and controller first.
