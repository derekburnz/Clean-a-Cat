# Studio report: helper wash rerun after PR 1170, main c4a3ffda, 2026-11-29

Verdict: FAIL. Lines 1, 3 and 4 fail. Head, lean and feet pass.

Setup: unsaved local place CleanACat_qc4a3ffd.rbxl, helperWash on, all OFF_BY_DEFAULT switches on except the six excluded. Jo, Sam and Lou at level 1. Frame iphone_13. Cats Smudge and Tux, both Scale 1. A per-frame sampler ran at 30 Hz and took about 7,400 samples. Tool gap means the nearest tool corner to any cat part box (negative means inside).

Better than 0d564b9: Sam steps in 0.53 studs and Lou 0.26, with leans up to 7.3 degrees. The tools are now 0.25 to 0.39 studs off the coat, down from 0.76 to 1.07. Jo still never leaves his idle pose (step 0.00, lean 0.0).

1. Brush within 0.15 studs on strokes: FAIL.
   - Scrub gap median: Lou 0.25, Jo 0.35, Sam 0.39. The 5th percentile is 0.20 to 0.27.
   - 0% of samples were within 0.15.
   - The nearest part is the Tail in 642 to 789 of about 1,000 samples per helper, then the Head. The brush works at the rear and side, not the back.
2. Lean under 36 degrees, head clear, feet planted, never in the tub: PASS.
   - Lean max: Sam 7.3, Lou 5.4, Jo 0.0. Step max: Sam 0.53, Lou 0.26, Jo 0.00.
   - Head lowest point: Jo 3.72, Lou 3.55, Sam 4.04.
   - Head gap: min 0.37 (Lou rinse). At the deepest lean: Sam 0.55, Lou 0.44, Jo 0.62 to 0.65.
   - Leg bottoms: 0.50, and 0.40 to 0.54 in soap.
   - 0 frames over the tub. 0 staff parts inside the cat.
3. Towel on the coat on pats: FAIL.
   - Dry gap median: Sam 0.31, Jo 0.33, Lou 0.62. Within 0.15: Sam 7%, Jo and Lou 0%.
   - Mostly nearest the head.
4. Shampoo tip over the back: FAIL.
   - Sam was over the Tail in 224 of 269 soap samples and over no part in the rest. The tail fault from issue 1135 is back.
   - Lou was over no part in 370 of 370 samples, 0.02 studs off the head, at the side.
5. Clipping: mostly PASS.
   - Sam's shower head went more than 0.15 studs inside the ear and head in 35 of 530 rinse samples.
   - Brush, towel and bottle: 0 deep frames.

Rinse (no pass line): the shower was within 0.15 of the coat 41 to 47% of the time, nearest the head.

Frame time with three helpers: 21,342 frames, mean 4.93 ms, worst 21.3 ms, 1 frame over 16.7 ms (Studio at a 240 fps cap).

Console: no new errors.

Pictures are on the PC in Clean-a-Cat-captures\2026-11-29\pr1170-helper-wash\:
- lou-reach-over-rim-smudge.jpg
- lou-rinse-smudge.jpg
- lou-scrub-tux-brush-at-rear-side.jpg
