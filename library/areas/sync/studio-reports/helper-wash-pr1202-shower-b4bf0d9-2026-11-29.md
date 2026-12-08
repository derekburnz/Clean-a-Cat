# PR 1202 shower smoke (issue 1137), sha b4bf0d92 (2026-11-29)

Same setup as 1201: unsaved local place from b4bf0d92, iphone_13, Jo/Sam/Lou, helperWash and usual switches on. Frame time measured with no samplers; then a light sampler for 200 s (tool corners 10 Hz, spray line 5 Hz, grip every frame). Raw numbers on the PC: Downloads\Clean-a-Cat-captures\2026-11-29\pr1202-shower\results.txt.

Summary: line 1 now PASSES; line 2 REGRESSED badly (shower head into the cat's head after the 30 degree tip).

## 1. Nozzle +X line meets the Body first: PASS
Tilt 31 degrees down (30 to 34). First hit: Jo Body 184/185 (Head 1), Lou Body 205/207 (Head 2), Sam Body 161/161.

## 2. Shower corners inside the cat <= 1% of frames: FAIL
Shower corner inside some cat part in 99.7 to 100% of rinse frames, all three. Head and ears over 0.15:
- Jo 371/372 (99.7%), max 0.31.
- Lou 410/416 (98.6%), max 0.29.
- Sam 301/323 (93.2%), max 0.30.
(1201: 0.3%.) Spot probe on Sam: the shower Handle disc (0.75 across) is 0.22 into the Head box; the head discs 0.08 and 0.20 in. These are box corners of round discs, so the true rim may be up to ~0.15 shallower, but the box test is the same as every earlier round.

## 3. Quick regression: PASS
- No other tool >0.15 into head or ears, except one towel frame for Jo (0.21).
- Head gap lowest Jo 0.17, Lou 0.11, Sam 0.16. WashStep -0.15 throughout.
- Hand jumps: none over 0.3 except one Lou soap frame at exactly 0.300. Over 0.05: soap 27 to 44, rinse 2.
- Brush within 0.15: Jo 95%, Lou 87%, Sam 81%, Body nearest. Towel 100%, Body nearest.
- Nothing touches the Tail.
- Frame time: no samplers 1 of 17,907 frames over 16.7 ms in 75 s (239 fps, worst 18.3); light sampler 0 of 49,874.
- Console: only usual local-place notices.
