---
name: finish-show
description: First build's finish showed nothing (issue 4142, finishShow, PR 4153): cause, fix, finish check, traps
---
Derek 2026-12-23 5:54 PM ET, picture of his wash tub with nothing else: "the first build tub upgrade shows nothing dropping in or highlighting when landing and no builder hitting animation to finish". He expects a build's finish to drop in, light up on landing and have the builder hammer, also for the tub builds the tidy spa draws no model for.

Cause (found by the new end to end check, not seen in Studio):
- BuildScene.canPlay wanted the Player attribute TutorialDone (server sets it at 2:45 of play, OutdoorWalkService). The Second Tub is 60 coins and 15 s, so a new or reset save's first build ended with nothing at all.
- With the mark set the sceneReal scene did play (camera, builder, dust, glow, pill), but by design nothing dropped in.
- Reduced Motion, a wash in progress, another scene or no camera spot also gave nothing.
- The scene switches were on in dev and live (none in dev-switch-hold.txt; compare run showed only starterAlways, ownerTest, figureWatch differing).

Fix (switch finishShow, off, on dev by itself; picks by the thread, Derek has not seen them):
- A tapped finish plays before the tutorial mark (canPlay(early)); this holds for every build's scene.
- The tub drops in: a copy of the own tub (standIn, without pieces ScrubController hides by LocalTransparencyModifier) falls piece by piece with dust and thud; the real tub is hidden (veilReal, emitters and beams off) only from the moment the frame loop starts, so any stop ends in finish() and shows it again. Landed pieces move to a Model "Landed" with one Highlight that grows per landing and fades with the camera (pure litAt): no blink.
- calmFinish: sparkle, glow, thud and pill with no camera scene, after a wash ends (waits up to 90 s).

Finish check: tools/cloudcheck/finishcheck.mjs (+ .luau), about 50 s, 36 checks: new save, later save, no camera, cut short. --selftest turns finishShow off. In check.yml (job motion), prepush --full, and prepush --screens when scene files change.

Traps:
- The fake world has no Workspace.Terrain, so Effects' burst emitters are never in the tree; world-shim now has ParticleEmitter:Emit and any instance's ShimEmits() gives the count.
- The fake world plays a tween to its end at once: a Highlight from Effects.glow reads transparency 1 on the next frame. Count the Highlight, not its look.
- A scene's falling pieces start only view.dropH up (3 studs for a real thing, REAL_DROP). Raise it there if Derek wants a higher fall; the camera frame must grow with it.
- luau-lsp (CI's judge) does not narrow an optional upvalue inside the frame closure: copy it to a typed local first.
- Still owed: a look on dev on a fresh save (Settings, Reset my game), on a phone too.

Follow-up, Derek 2026-12-23 8:12 PM ET: "also make sure the tub issues are not on other builds" (issue 4159, switch finishEvery, PR 4163; PR 4153 merged).
- finishcheck now plays every offered build (about 3.5 min; --only id,id for a few; selftest plays Counter1). Found: all 25 builds with a scene had camera, builder and drop; none lit up on landing (one glow at the end); CatHotel (back door) and Rinser2 (hose, own tub) dropped nothing.
- finishEvery: the Landed holder and its one Highlight for every scene with pieces; every real thing with a model drops in; a model the server redraws mid-scene (door) is hidden again every 0.25 s (veils).
- Left alone, reason printed by the check: HotelRoom3 and 4 in the playroom hotel (a place, no model: builder, dust, pill), tub looks (built on purchase), Spa Levels and BubbleWallpaper (own scenes, scene check).
- Trap: a check that draws the spa must fire plot.DescendantAdded for each drawn model, or the scene's watch for the server's own model misses it and the copy lingers 1.4 s.
