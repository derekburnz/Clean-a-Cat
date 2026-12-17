---
name: daily-card
description: 7 day Daily card look and gifts, advent door order (Derek 2026-12-16, PR 3339): switches, picks, traps
---

Derek 2026-12-16 8:48 AM ET (phone pictures): Claim must not have its own row; reward pictures must fill the card and sell coming back tomorrow; build skip (Finish now) is a lame gift, remove it; advent must offer older waiting doors first.

PR 3339, three switches, off by default:
- checkinBig (issue 3287, client): no foot row, the whole Today card is the Claim button with a drawn green pill; pictures sized from the card; count on the corner; next card pink and "Tomorrow" once today's is taken. UI/CheckinCard drawBigTile, CheckinViewRules count and tag.
- checkinNoSkip (issue 3288, server list): day 3 is 3 Catnip Bubble Bombs, day 6 is 2 Royal Crates. A thread's pick, not yet Derek's call. CheckinRules.rewards reads the switch itself, so every reader agrees.
- adventOldest (issue 3289, client): AdventCard took the last waiting door; AdventViewRules.ready takes the lowest.

Open for Derek: door 14 showed missed because adventTwoDays gives a door two UTC days (shut 7 PM ET the next day). Missed doors are gone by his 2026-12-08 rule; he may want a catch up (not built).

Traps:
- Kit.fitWide never shrinks under the asked size (it only limits growth with bigger player text). For a word that must fit, widen its box or use Kit.shrinkToFit / Kit.keepText.
- A round pill tag holding "Tomorrow" fails pillfit on smallphonedev (text floor 14 px); the tag has 8 px corners instead.
- A count over a picture fails coverpic past 15% at phonecomfort; keep it about 0.18 of the picture and Kit.keepText.
- uigate --sizes with a size named twice dies with only the Node version printed.
- notchdev AdventLate has two notch findings on main (not from this PR).
- Gate pictures show glows where real pictures draw; Derek must judge the look on dev.
