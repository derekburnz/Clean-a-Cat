# PR 1192 mirrored wash stands, sha 75c5f283 (2026-11-29)

Local unsaved place from origin/main 75c5f283 (has 1192 and 1193). Seeds Jo/Sam/Lou, iphone_13. Three server starts: wide (bigSpa + wideStreet on), big (wideStreet off), small (bigSpa off). Helpers and stands exist only on Plot1; WorkerSpots were carried into every plot frame with a 2.2 x 5 x 1.6 body box, listing parts within 0.5 studs (ignoring floor, own stand and staff). Paths: client watcher tested each helper torso box every 0.1 s.

Summary: mostly PASS. Lou's spot is 0.32 studs from Sam's stand on every layout; helpers overlap each other on the wide layout's walk to the counter.

## 1. WorkerSpot sides clear, helper paths clean: PASS with two notes
- Spots (plot frame): big/wide Jo (-20.7, 1.6), Sam (2.8, 1.6), Lou (-3.2, 1.6); small Jo (-17.7, -4.4), Sam (2.8, -4.4), Lou (-3.2, -4.4). Each 1.99 from its tub centre, on the +x side.
- No wall, station, counter or prop within 0.5 studs of any spot on all 6 plots x 3 layouts.
- Exception on every layout: Lou's spot is 0.32 studs from Workers.Sam.CleanACat_Station_WashStandSam (mirroring put Lou between Lou's tub and Sam's tub).
- Paths: wide (~4,500 samples) no non-staff part crossed, but helper bodies overlapped on the shared counter walk: Jo with Sam and Jo with Lou ~14 samples each (~1.4 s), plus a few limb touches. Small (~2,150 samples): Lou's torso clipped CleanACat_Prop_ToolsBoard for 2 samples (0.2 s), no helper overlap. Big: spots only, paths not logged.

## 2. Cat face and progress bar clear: PASS
Wide and small, player-height camera in front of each stand.

## 3. helperWash on: beside the flank, tail far: PASS
100% of samples, all helpers and steps, nearer the head than the tail. Never over the tub; torso front 0.19 to 0.22 short of the rim. Brush no longer nearest the Tail.

## 4. Console: PASS
No new errors (only local-place lines and rbxassetid://203785492 x3).

Captures on the PC: Clean-a-Cat-captures\2026-11-29\pr1192-stands\ (wide-sam-and-lou-stands.jpg, wide-jo-stand.jpg, wide-play-camera-overview.jpg, small-sam-stand.jpg, small-jo-stand.jpg).
