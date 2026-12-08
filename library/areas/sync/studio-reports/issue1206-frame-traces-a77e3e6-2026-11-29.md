# Issue 1206 frame traces for Motion-FX, sha a77e3e64 (2026-11-29)

Same setup as the 1207-1209 run: dev switches with helperWash and walkFloor on, Jo/Sam/Lou seeded, iphone_13, wide layout. All measured on the client.

## (1) Helper jump: happens when a fetch STARTS
Not at the end of a fetch or the start of a wash. Pivot and Body move together by the same amount. All 6 jumps along -z from the home spot (z 1.555), Washing false, server time minus FetchAt 0.05 to 0.09 s on the jump frame, i.e. the first frame of the fetch walk just after FetchAt is set.
- Jo 0.848: (-20.745, 0.500, 1.555) to (-20.744, 0.500, 0.707). Body y 3.100 both frames. WashStep, WashLean nil. FetchAt nil before, 0.08 on the jump.
- Sam 0.427: z 1.555 to 1.128. FetchAt nil, then 0.05.
- Lou 0.791: z 1.555 to 0.764. FetchAt nil, then 0.09.
- Sam 0.501: z 1.555 to 1.054. WashStep -0.15, WashLean 0. now-FetchAt 12.60 before (previous fetch), 0.06 on the jump.
- Jo 0.492: z 1.555 to 1.063. 16.61, then 0.05.
- Lou 0.586: z 1.555 to 0.969. 14.60, then 0.07.

## (2) Foam back on after the photo: WashQuiet restores it
Emitter is the same pooled instance the scrub uses: Workspace.Terrain.CleanACat_Fx_foamTrail.foamTrail. The script turning it on is Spa/WashQuiet, not the foam code.
Trace (Rosette, paid): PhotoTaken 154.404, input released 154.449, emitter Enabled true at Rate 3.0 at 155.113. After the photo ScrubMove fired 0 more times (799 total). Stage stayed "done", no input held, nothing called Effects.stream/streamFrom/stopStream (all wrapped with tracebacks; only stream calls were from EffectsController:213 during the scrub).
Cause, reading WashQuiet.luau:
- While the wash screen is up, quietOne switches off every emitter in the room except the wash's own pieces; the pooled emitters in Terrain are not exempt.
- Its watcher catches the owner turning the emitter on (each stream call during scrub) and records wanted = true.
- WashQuiet.stop() sets it.Enabled = enabled (line 177) when the wash screen closes, ~0.7 to 1.4 s after the photo.
- Effects.stopStream only sets Enabled false and leaves Rate 3, so the restored emitter keeps running.
- Side effect: during the scrub WashQuiet keeps flipping the foam back off (Enabled change signal fired constantly), so on the wash screen the scrub foam is probably suppressed too.

## (3) Tub swap: pivot jumps along +z only
Pivot height unchanged; yaw -180 both sides.
- Suds (opening): carried Workspace.CleanACat_OpeningScene.CleanACat_Cat_Suds_Dirty_Loaf pivot (0.045, 2.531, -12.371), box centre (0.012, 3.491, -12.015), size (1.842, 1.920, 3.258), bottom 2.531. Tub cat (0.012 s later) Workspace.PH_SpaPrototype.CleanACat_Cat_Suds_Dirty_Sit pivot (0.000, 2.531, -12.000), box centre (0.234, 3.890, -11.962), size (2.041, 2.842, 2.021), bottom 2.469. Delta pivot (-0.045, 0, +0.371) = 0.374; bottom -0.062; box centre (0.222, 0.399, 0.053).
- Moonstag (paid): carried Workspace.CleanACat_CarriedCat pivot (0.000, 2.531, -12.561), box centre (0.049, 3.753, -12.073), size (2.057, 2.444, 3.623), bottom 2.531. Tub cat (0.026 s later) CleanACat_Cat_Moonstag_Dirty_Sit pivot (0.000, 2.531, -12.000), box centre (0.189, 4.208, -12.036), size (2.169, 3.499, 1.998), bottom 2.458. Delta pivot (0, 0, +0.561) = 0.561; bottom -0.073; box centre (0.140, 0.455, 0.037).
- Prism last run: 0.69. The carried loaf's pivot sits 0.37 to 0.69 behind the tub spot in z, depending on the cat.

No new console errors.
