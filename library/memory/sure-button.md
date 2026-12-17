---
name: sure-button
description: Confirm button (issue 3283, sureClean) and can't afford red (issue 3372, shortRed), PR 3431: causes, design, traps
---

Both in PR 3431 (one branch, one switch each). Lasting calls are on the vault page library/vault/preferences/ui-and-look.md.

## Confirm button (Derek 2026-12-16 8:42 AM: "the green on green buttons for confirming things looks bad")
- A thread's reading (not confirmed by Derek): the second tap confirm state, where a price tapped once turned into the mint green tick picture (Icons "Check", a green disc) on a green button. Five places: Town Stall slot, Event Booth item and Snow Crate row, Snow Globe bells roll and shard buy (the `Sure` button).
- Not changed: white words with a dark green outline on the big green buttons (Save, Claim; calmWords, Derek's own ask 2026-12-06). If he meant those too it is a new issue.
- Design (UI/SureButton, shared/SureButtonRules): same green face, a white round badge with a deep green tick drawn from two round bars (no upload) and one word, "Buy?" or "Roll?". In a tile too narrow (Event Booth at Roblox's largest text) the word goes, the badge stays.
- Dropped: the tick picture on a cream button (reads as a plain button) and on the gold price button (did not look tapped).

## Can't afford red (Derek 10:03 AM: "the red when not being able to afford something looks more like a pink then red its not obvious")
- Cause: can't afford was grey (issue 825), but each window's grey has a little lilac (C9C4CF, A39DAA, C9C2D0), so warmTheme (WarmThemeRules.fill) reads it as purple and draws raspberry pink.
- Fix (UI/ShortLook, shared/ShortLookRules): one red FF5A4D to D92B2B for Build, Helpers, the tub tab (state "short" only), Stall, Event Booth, Snow Globe.
- Left open: every other lilac grey (locked, busy, taken gift, Looks tabs) is still pink under warmTheme. A neutral grey would fix it; not filed.

## Pictures
Shared folder work/3283-sure-button/before-after.png and work/3372-cant-afford-red/before-after.png.

## Traps
- The cloud gate does not turn rotated frames: the tick shows as two flat bars there. Judge it in the mockup or on dev.
- In a dev state gate size every dev switch is pinned on, so a scene cannot turn a new switch off for a "before" picture; use the plain phone size.
- A scene that leaves the snow globe open (UI.setGacha(true, ...): PhoneFill, SnowGlobe) makes the Event Booth draw only the globe's button for every later scene. Booth scenes call EventBoothWindow.setGacha(false) first.
- The Snow Globe with no results clips the roll cards' top outline at tablet and desktop sizes (strokeclip); give a scene results. Not checked on main alone.
- In dev state the tub looks are tier locked; build every SpaTierRules.TIERS id to get a "short" button.
- Cloud prepush --full ran 80 min on the four dev state sizes without finishing (2026-12-16, again). Side gate runs slow it more. Use the quick set plus own scenes at all gated sizes (`--gated --scene A,B`, about 5 min for 14 scenes) and say so on the PR.
- BuildWindow is near 200 locals: require a new module inside a helper.
