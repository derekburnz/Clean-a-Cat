---
name: hud-ready
description: Empty HUD buttons on join (hudReady, 3872), stuck emoji stand-ins on dev (3999), second friends icon (oneInvite)
---
- Derek 2026-12-22 9:34 AM ET: "my ui buttons was empty and is slowly loading in... this should never happen"; and "don't know why their is a 2nd friend symbol beside money we don't need that".
- Empty buttons, cause read from code (not measured on a device): the loading screen left at 6 s whatever was loading, and the join preload fetched every icon and 48 cats beside the HUD's own pictures.
- Fix hudReady (issue 3872, PR 3925): UI/HUD/PictureReady loads PreloadRules.HUD_FIRST first; buttons and loading screen wait, 10 s from client start at most; then a stand-in covers a late picture (Icons.drawCovered). A new HUD button's picture must go in HUD_FIRST or gate scene HudReady fails.
- Friends chip, reproduced in the gate: the first-wash calm hides the top row Invite button, the chip drew instead, and SideButtons.setCalm redraws only the side buttons, so the chip stayed. General trap: SideButtons state changes do not redraw HUD/init. Fix oneInvite: the chip never shows while inviteTop's row is the invite's place.

Stuck stand-ins (issue 3999, Derek 2026-12-22 5:10 PM ET: "dev has random placeholder images on top of the proper images", "make sure its all the same version live and dev"):
- What he saw on dev: emoji over the menu pictures (a "24" store on Shop, face on Helpers, flat cat on Pets, clipboard on Quests). Live was clean because hudReady was never on in live.
- Cause: Roblox turns an ImageLabel's IsLoaded true with NO changed signal. drawCovered took its stand-in away on that signal, so it stayed; PictureReady counted pictures from the same signal, so it counted none: every join waited the full 10 s HUD_HOLD, then every button got a cover.
- Why the gate missed it: ui-shim fired a changed signal on an IsLoaded write, and scene HudReadyLate called the cover's look by hand.
- Fix: Icons.whenIn(label, fn) and a frame look that runs only while something waits; drawCovered and PictureReady.fetch use them. PictureReady drops its layer and count when the switch goes off and fetches afresh when it goes on. ui-shim: IsLoaded writes are silent; UIShim.latePictures(true) makes every picture read "not in" until a scene writes it. Scenes HudReadyCounts and HudReadyLands fail on the old code (18 stand-ins stay).
- State 2026-12-22: fix merged as PR 4035 (6:04 PM ET), on dev since the 6:17 PM ET publish (run 51195766867). hudReady set true in dev again at 6:31 PM ET (flags run 51198446968); it had been set false there at 5:12 PM by the live push thread. On in live too since live 108 (29958ac1, 9:06 PM ET).
- Trap: a publish.yml run can end "success" with its build job skipped (its check run on main was cancelled by a newer merge). Read the job "Build with Rojo and upload" before calling a merge published to dev.
- Gate trap: dev's switch state pins a switch on (h.flag false is ignored); to restart PictureReady's fetch in a scene write the attribute LiveFlag_hudReady false then true directly.
- Still leans on the IsLoaded signal: LoadingScreen's tip bubble (line 573; told to the issue 3997 thread, its file). PadKey and CrateShelf already look by time.
- Not seen on a device yet: the gate cannot load real pictures. Derek's dev join decides: real pictures only, and the loading screen not held 10 s by the HUD.
