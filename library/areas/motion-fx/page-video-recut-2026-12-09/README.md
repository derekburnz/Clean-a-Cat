# Page video recut 1 (issue 1798)

`clean-a-cat-page-video-recut-1.mp4`: 25 s, 1920x1080, 30 fps, H.264, with the game's own synth song Warm Bubbles (CleanACat_Music_SpaA, original, no voice). 6.4 MB. Nothing is uploaded: Derek watches first, then uploads it himself under the group.

Cut from the 2026-12-09 takes (main b7ef303, new dirt, finished spa, soft light). `shots.txt` lists each shot: take file, start second, length, crop (w:h:x:y). The takes stay on Derek's PC (Downloads\roblox\video\2026-12-09); the cut is rebuilt with one ffmpeg call (crop, scale to 1920x1080, concat, music trimmed to 25 s with a fade).

| Time | Shot | Take |
|---|---|---|
| 0 to 5 s | Mud coming off LilacCloud (Epic), close crop | montage2 27 to 32 s |
| 5 to 9 s | Foam on Caramel | montage3 33 to 37 s |
| 9 to 12 s | Brush step | fivestar 106 to 109 s |
| 12 to 15 s | Bow drag onto the cat | fivestar 131 to 134 s |
| 15 to 18.5 s | Bow on, photo, bubble wipe | fivestar 144.5 to 148 s |
| 18.5 to 21.5 s | Recap card 5 of 5 stars | fivestar 148.6 to 151.6 s |
| 21.5 to 25 s | Spa orbit | spa_orbit 2 to 5.5 s |

Checks: no player name, chat or player list; no Starter Pack card, sale badge, Robux price or coin count; the crops remove the Roblox menu buttons; no added text (the pills "Rub the mud off" and "Drag the bow onto the cat" are the game's own hints); no voice.

## Known flaws and what a retake would fix
- The new mud (grimeCoat) is faint even on the light cat. LilacCloud shows it best of the takes, but a retake with a plain white or pale grey cat, scrubbed with real strokes at once (no idle hint), would give a stronger first 3 seconds. The brown Cocoa five star take is too dark for the hook, so it is used only for brush, bow, photo and recap.
- Takes are 1443x812 scaled up, so the close crops are soft.
- The brush shot shows little sparkle; a retake of the brush step on a light cat would be better.
- No Rare customer in the run, so no Rare montage and no crate reveal. The counter and walk-in takes were left out because they show event pills, a Robux tile and customer name bars.
- Recap is a second recording joined inside the bubble wipe, so the card is the five star take.
