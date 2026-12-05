# Studio report: helper wash rerun after PR 1180, main e4bc0f9d (2026-11-29)

Verdict: FAIL. Lines 1 to 3 fail and line 4 passes. Jo now moves.

## Setup
- Unsaved local place CleanACat_qe4bc0f9.rbxl with helperWash on.
- Jo, Sam and Lou at level 1. Frame iphone_13.
- 30 Hz sampler, about 8,300 samples.
- Cats: Tux, Toffee, Muffin, Cotton, Marble, Inky and Smudge, all Scale 1.
- My character stayed at the spawn (-5, 3.5, -7), out of every helper's path.

## Results

### 1. Brush within 0.15 studs, on the back: FAIL
- Scrub gap medians: Sam 0.26 (p5 0.20), Jo 0.39, Lou 0.50.
- 0% of samples within 0.15.
- Nearest part:
  - Sam: Head 1181, Tail 299.
  - Jo: Head 591, Tail 94.
  - Lou: Head 979, Tail 26.
  - Body: 0 for all three.
- Mud sink: 0 frames with the brush inside a mud piece.

### 2. Towel on the coat: FAIL
- Sam: median 0.16, 40% within 0.15, nearest Head.
- Jo: median 0.30, 0% within 0.15.
- Lou: median 0.36, 0% within 0.15.

### 3. Shampoo tip over the back: FAIL
- The tip was over no cat part in 375 of 381 samples (Sam), 304 of 304 (Jo) and 317 of 321 (Lou).
- Sam was over the Tail in 5.
- Sam's bottle presses against the head (median gap -0.05).

### 4. Head clear, lean under 36 degrees, feet planted: PASS
- Lean max: Sam 6.3, Jo 4.9, Lou 5.0 degrees.
- Step max: Sam 0.50, Jo 0.44, Lou 0.42 studs.
- Head lowest point: Sam 4.06, Jo 3.74, Lou 3.57.
- Head gap at max lean: 0.45 to 0.73. The minimum was 0.39 (Lou, rinse).
- Legs at 0.50, and 0.40 to 0.54 while pouring.

## Other findings
- **Jo now moves:** step 0.42 to 0.44 studs and lean 4.8 to 4.9 degrees (0 on c4a3ffda).
- **Clipping:** 0 frames more than 0.15 inside the cat. Sam's rinse sits nearest EarL with a median gap of 0.13, touching but not inside. Nothing went over the tub.
- **Rinse coverage (within 0.15):** Sam 70%, Jo 4%, Lou 0%.

## Room rays
Each ray starts at the helper's Body frame, 0.6 and 1.5 studs down, and runs 3 studs along the flattened LookVector.
- **Jo:** the upper ray hits CleanACat_Station_WashStandJo at 0.39 and the lower ray hits it at 0.46.
- **Sam:** the upper ray hits WorkerCat_Sam's CleanACat_Cat_Tux_Dirty_Sit_Body at 1.81. The lower ray hits CleanACat_Station_WashStandSam at 0.41.
- **Lou:** the stand base part at 0.41 and 0.47.
- The low ray always hits the helper's own stand base part about 0.4 studs ahead. With the 0.4 body depth and 0.3 CLEAR, that leaves no room to step in.

## Performance and console
- Frame time with 3 helpers: mean 4.67 ms, worst 18.7 ms, 1 frame over 16.7 ms.
- No new console errors.

## Pictures
On the PC, in Clean-a-Cat-captures\2026-11-29\pr1180-helper-wash\:
- sam-scrub-tux-1.jpg
- sam-brush-closeup-on-tux-back.jpg
