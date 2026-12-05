# PR 1204 shower check (issue 1137), sha 56601b4e (2026-11-29)

Revert of 1202's shower tip to 0.35. Same setup as the 1202 run: unsaved local place from 56601b4e, iphone_13, wide layout, Jo/Sam/Lou, helperWash and usual switches on. Frame time first with no samplers; then the same light sampler as 1202 for 200 s. Raw numbers on the PC: Downloads\Clean-a-Cat-captures\2026-11-29\pr1204-shower\results.txt.

Summary: all three lines PASS. The shower is back about where 46bb2ad had it.

## 1. Shower corners >0.15 into head or ears <= 1% of rinse frames: PASS
- Jo 4/495 (0.8%), max 0.22.
- Lou 0/338, max 0.15.
- Sam 0/382, max 0.09.
(46bb2ad 0.3%; 1202 93 to 99.7%.)

## 2. Spray line tip to beam end hits the Body first: PASS
Jo 248/248, Lou 169/169, Sam 191/191.
For comparison, Nozzle +X (tipped 19 to 20 degrees down) hits the Head first in most samples: Jo 248/248, Lou 158/169 (Body 11), Sam 113/191 (Body 78); still clips the bottom edge of the head box, as on 46bb2ad.

## 3. Unchanged vs 1202: PASS
- Brush within 0.15: Jo 96%, Lou 91%, Sam 78%, Body nearest (1202: 95, 87, 81).
- Towel 100%, Body nearest.
- Head gap lowest Jo 0.22, Lou 0.10 (scrub), Sam 0.20 (1202: 0.17, 0.11, 0.16). WashStep -0.15 throughout.
- Hand jumps over 0.3: one Lou soap frame at 0.303 (1202: 0.300); none in rinse.
- Nothing touches the Tail.
- Console: usual local-place notices only.
- Frame time, no samplers: 1 of 17,938 frames over 16.7 ms in 75 s (239 fps, worst 17.0 ms).
