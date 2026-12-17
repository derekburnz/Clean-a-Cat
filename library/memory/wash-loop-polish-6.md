---
name: wash-loop-polish-6
description: Wash loop polish last item oneGuide (issue 3228): tub guide card cause, popup over window
---
- 3228 (PR 3231, oneGuide, 2026-12-16): rules in shared/OneGuideRules, client only (BubbleController, UI/init). Not yet seen in Studio; needs a new save check on dev.
- Cause of the late "Bring the cat to the tub" card: recapPickWide did show it with the tap on "Open the spa!", but Suds's wash screen was still up, so popupHold's calm after a wash kept the bubble out of sight until about 4.3 s (UI.bubbleOutOfCalm does nothing while washFocus is true). Its stay is 6 s from the cat at the door, so it closed 2.9 s after it became visible.
- Fix picked (the issue's "fewer pop-ups" option): with oneGuide on and the finger on (washShowHow and firstPointer) the firstCustomer card never shows; the "Take the cat" then "Put the cat in the tub" finger guides. Finger off: card as before.
- Crate popup over the Shop: popsWait counted an open window as free for popups already waiting. With oneGuide on a waiting popup also waits out a window (holdPop loop); a popup arriving while a window is open (bought or claimed there) still shows at once. The slow Shop X was the popup taking the tap.
- Not done: a server crate notice that first arrives while a window is open still shows over it.
