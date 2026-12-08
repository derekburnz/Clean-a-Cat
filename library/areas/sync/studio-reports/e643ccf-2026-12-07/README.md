# PR 1953 checks and issue 1957, local build of main e643ccf

Sync-Agent, 2026-12-07. Local Rojo build in Studio Play (no dev join, so Derek's save was not touched). Switches held like dev: all on except the 22 in dev-switch-hold.txt (catVariants included). waitSeats was turned on locally for the 1957 repeat only. Local save seeded: 50,000 coins, 40 stars, old save, Second/Third/FourthTub, Rinser1, parked FrontGarden and TowelRack, jar 5 tips, guide at "Wash a special visitor's cat", first visitor done, check in at day 1 then day 2. Studio closed 08:43 UTC.

| Check | Result | Numbers | File |
|---|---|---|---|
| specialGoal: visitor within 30 s | PASS | line full (6) from 11 s; the visitor (Pearl) walked in at 88 s, at the first free place. With the switch off this save waits 8 to 15 min | |
| buildPark: Old builds line | PASS | "Old builds: Heart bars last 15% longer, +10% tips on wet cats" under the rows; no FrontGarden or TowelRack model in the world | oldbuilds.png |
| 1933 Hand Jug | PASS | Rinser1 placed once, on the main tub; none on the three hidden tub spots | jugs.png |
| 1921 jar bar | PASS | full jar: fill 48.9 x 5.8 equals the track, inside the Edge frame (51.1 x 8) | jarbar.png |
| 1922 Take pill | PASS | pill sits above the face ring and heart bar | take.png |
| catBack: Put back | PASS | carried cat went back on its counter mat, Take pill over it again | putback2.png |
| 1935 trimmer | PASS | clipper drawn in front of the paw, over the claw | trimmer.png |
| 1924 brush after bath | PASS | after the rinse, the brush step holds the brush; the shower head stays on the side table | brush-after-bath.png |
| 1928 perfume bottle | NOT CHECKED | the asset CleanACat_Tool_Perfume is in Assets, and the special cat's list shows "Spritz the perfume", but its rinse stalled at 92% (see below) | rinse-stuck-92.png |
| checkinBest | PASS | card: no bow, no plain coin day. Day 2 gave BubbleShampoo 5 and SpeedySoap 5. Day 3 gave a saved Finish now; the Build window offered "Finish now, Use saved" and it finished the Wood Counter with coins unchanged (49,400) | checkin-card.png, checkin-claimed.png, finishnow-used.png |

Notes
- Special visitor Bathtile: the rinse stopped at 92% and would not move with any stroke or hold; the camera was wider than for a normal cat. Not checked further.
- "Put back" pill also shows while standing at the tub, far from the counter.
- Finish now "Tap again to use it": a second tap 1.8 to 2 s later only showed "Tap again" again; two taps 0.3 s apart used it.
- The Day 3 reveal shows a gift box, while the card tile shows the hammer.
- A tap on the "2 builders" pill gave a session-only TEST Second Builder (owner test mode in Studio, no Robux, not saved).

Issue 1957: the Waiting Chairs row is right while its timer runs ("Ready in 45s" at 0.67 s) and shows "Build 200 / 45s" once the timer ends and the build waits for its tap; it stays that way through a close and reopen until "Tap to finish" is used. Files 1957-*.png.
