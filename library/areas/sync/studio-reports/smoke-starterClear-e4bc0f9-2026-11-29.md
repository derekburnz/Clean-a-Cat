# Studio report: combined switch smoke test and starterClear recheck, main e4bc0f9d (2026-11-29)

**Setup**
- Fresh unsaved local place.
- No seeds, so every run was a real first session.
- All OFF_BY_DEFAULT switches were on except the six excluded. That includes helperSettle, starterClear, counterDirt, recapAfterWalk, cheerFx, catIdles, heldDirt and loafCarry.
- A per-frame client logger was running.
- The character was moved only with qaWalkNamed.

## Smoke test, from join to the third served cat
Each run followed the same flow: opening box, carry Suds, wash Suds, then 3 customer cats. Wash steps were driven by TestStep. The bow and photo were real taps.

- **iphone_7 run.** Photo times from join:
  - Suds 112.3 s
  - Inky 178.0 s
  - Smudge (level 1) 217.4 s
  - Patches (level 2) 271.5 s
- **Desktop run** (1502x801). I hired Jo after cat 2. Photo times from join:
  - Cotton 147.3 s
  - Muffin (level 1) 182.5 s
  - Smudge (level 2) 236.9 s

### Switch interactions
1. **Starter ad blink (starterClear).**
   - On iphone_7 it blinked once while I took cat 3 at the counter and the Suds bubble closed: shown 243.60 s, hidden 243.71 s (0.11 s on screen), shown 245.94 s, hidden 246.42 s.
   - No blinks on desktop.
2. **Recap hiding the cheer:** no clash.
   - Each walk-out lasted 3.28 s and the recap card appeared on the frame it ended.
   - No build finished during either run, so the build cheer was not tested against the recap.
   - The claim sparkle appeared at the tap point.
3. **Helper taking an unsettled cat:** none. Jo's only fetch took Pip about 50 s after Pip sat. Pip's held copy showed 5 pieces, which is correct for level 2.
4. **Dirt levels:** correct everywhere.
   - Counter: levels 1 to 4 show 5, 10, 18 and 26 pieces.
   - Player-held copies: level 1 shows 1, level 2 shows 5.
   - Helper copy: level 2 shows 5.
5. **Idle poses against the carry or the walk-out:** no clash. Held copies never carried an Idle mark.

### Other things that looked off
- In both runs the first customer cat (the tutorial cat) had no walk-out and no recap card. Coins still went up. This may be by design.
- On iphone_7 the Suds bubble title is cut off: "Bring the cat to..."
- On the first frame of "Meet Suds!" the recap portrait and header icon were blank. They filled in about 1 s later. One icon still reported not loaded.
- On desktop, at cat 2's photo, the side buttons were mid-slide and the Helpers button was cut to "elpers" at the left edge. The Starter ad's pack image was also blank. Both settled within about 1 s.

### F9
No game errors. Only:
- rbxassetid://203785492 "Asset type does not match" 3 times per Play
- the local-place DataStore and MemoryStore lines

### Pictures
On the PC under `Clean-a-Cat-captures\2026-11-29\`:
- `smoke-iphone7\`
  - meet-suds-pictures-blank-first-frame.jpg
  - bubble-title-cut-bring-the-cat-to.jpg
  - cat1-served-inky.jpg
  - cat2-recap-smudge.jpg
  - cat3-served-patches.jpg
- `smoke-desktop\`
  - cat1-served-cotton.jpg
  - cat2-photo-side-buttons-mid-slide-helpers-cut.jpg
  - cat2-recap-muffin.jpg
  - cat3-recap-smudge.jpg
  - ipad-checkin-claim-sparkle-at-tap.jpg

## starterClear recheck (replaces the C2 FAIL)

### iphone_13
1. **Ad steps aside when a cat is under it: PASS.**
   - The ad sits at GUI (583, 81), 150x145.
   - Place 3's cat projected to (652, 186), which is inside the ad's box. The ad stayed hidden.
   - It came back at the same spot once the view cleared.
2. **Ad returns about 1 s after the camera turns away: PASS** (1.01 s).
3. **Suds bubble still hides the ad: PASS.** The ad was hidden for the bubble's full 6 s and returned on the frame the bubble closed (iphone_7 and desktop logs).

### iPad
- The ad is at (997, 99), 162x162.
- The counter cats sit lower on screen (y 345 to 404), so in the normal play view the ad covers only the street.
- I tried about 50 camera angles and none put a cat under the ad. Lines 1 and 2 could not be reproduced on iPad.

### Pictures
On the PC under `Clean-a-Cat-captures\2026-11-29\starterClear-recheck\`:
- iphone13-counter-in-view-ad-stepped-aside.jpg
- iphone13-turned-away-ad-back-after-1.01s.jpg
- ipad-counter-view-ad-shown-no-cat-under.jpg
