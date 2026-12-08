# PR 1201 shower round (issue 1137), sha 46bb2ad1 (2026-11-29)

Same setup as 1200: unsaved local place from 46bb2ad1, iphone_13, wide layout, Jo/Sam/Lou, helperWash and usual switches on. 30 Hz sampling for 220 s, a 15 Hz spray-line probe through rinse, and a 75 s follow-up probe. Raw numbers on the PC: Downloads\Clean-a-Cat-captures\2026-11-29\pr1201-shower\results.txt.

Summary: line 1 FAIL by the Nozzle +X line (still enters the Head first); the beam itself lands on the Body. Lines 2 and 3 PASS.

## 1. Spray line meets the Body first, tipped down
Tested two lines against Head, ear and Body boxes, stepping 0.02 studs (mud, tangle, foam ignored).

A. Nozzle along its parent's +X, tipped 18 to 20 degrees down (range 15 to 25). First part hit:
- Jo: Head 543/543; in 26 no Body within 3 studs.
- Lou: Head 526/558 (94%), Body 32.
- Sam: Head 353/574 (61%), Body 221.
Hits at height 3.53 to 3.63; seated cat head box 3.53 to 4.61, body box 2.76 to 3.78, so the line clips the bottom edge of the head box. When Head comes first the line runs 0.18 (Lou, Sam) or 0.27 (Jo, max 0.33) through the head before reaching the Body, and the entry point is not inside the Body box. A slightly steeper tip, or the nozzle ~0.1 to 0.15 lower, should clear it.

B. Nozzle to the beam end (~0.6 long): Body first in all but 2 samples (Jo 541/543, Head first in 2; Lou 558/558; Sam 574/574).

## 2. Tool corners >0.15 into head or ears: PASS
- Shampoo 0, brush 0, towel 0 (max 0.12).
- Shower: Jo 3/1087 (0.3%, max 0.31), Lou 0/1118 (max 0.14), Sam 3/1144 (0.3%, max 0.18). Under the 1% bar. Head is still the nearest cat part to the shower in almost every rinse frame.

## 3. PR 1200 lines: PASS
- Head gap > 0 every step; lowest Jo 0.18, Lou 0.11 (rinse), Sam 0.17. WashStep -0.15, WashLean 0 every frame.
- Hand jumps over 0.3: none for shampoo or shower. Over 0.05: shampoo 27 to 48, shower 2 to 5. Largest 0.28.
- Brush within 0.15: Jo 97%, Lou 82%, Sam 90%; Body nearest; mud sink 0. Towel 99 to 100%, Body nearest.
- No tool corner inside the Tail.
- Frame time: samplers off, 0 of 14,391 frames over 16.7 ms in 60 s (240 fps, worst 15.4 ms). With the heavier samplers on, 669 to 2242 slow frames, caused by the sampler (extra Tail test on every corner), not the game.
- Console: only usual local-place notices.
