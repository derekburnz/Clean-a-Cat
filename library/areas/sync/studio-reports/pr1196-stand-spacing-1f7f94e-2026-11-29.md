# PR 1196 (issue 1195) stand spacing, sha 1f7f94e0 (2026-11-29)

Local unsaved place from 1f7f94e0. Seeds Jo/Sam/Lou level 1; Garden, VipRoom and CatHotel marked built (back door open). All OFF_BY_DEFAULT switches on except the six excluded. Three server starts: wide (bigSpa + wideStreet), big (wideStreet off), small (bigSpa off). Method as in the 1192 check: WorkerSpot + facing carried into all 6 plots, 2.2 x 5 x 1.6 body box, smallest gap to any part (ignoring floor and own stand); stand bounding boxes vs door parts; door walks with qaWalkNamed.

Summary: line 1 PASS (Lou to Sam's stand 0.82); line 2 not met (both stands' outer edges reach their door frames; back door walkable; VIP doorway is filled on every layout); line 3 PASS.

## 1. Every WorkerSpot >= 0.5 from other stands, walls, door frames, props: PASS
- Spots (Plot1): wide/big Jo (-20.74, 1.56), Sam (3.06, 1.56), Lou (-3.44, 1.56); small same x at z -4.44. Sam and Lou each moved 0.30 outward; each 1.99 from its tub centre.
- Lou to Sam's stand 0.82 on all three layouts (was 0.32).
- Every other spot has nothing within 2 studs on all plots. Only Plot1 has stands, but plot layout is the same everywhere.

## 2. Stands inside their door edges: NOT MET (all three layouts)
- Sam's stand x -1.77 to 3.73; back door left post (Stations.BackDoor.CleanACat_Area_BackDoorOpen) x 3.50 to 4.00: overlap 0.23 in x, touching in z (stand z ends 5.71, small -0.29; post z 5.67 to 6.05, small -0.33 to 0.05).
- Lou's stand x -8.27 to -2.77; Stations.VipDoorFill.CleanACat_Area_VipDoorFill x -16.06 to -7.94: overlap 0.33 in x, 0.06 gap in z.
- Player walks: back door GardenGate to GardenInside 1.1 s straight through and back, all layouts: PASS. VIP door: doorway filled on every layout (VipDoorFill; VIP Room replaced by the Cat Hotel), nothing to walk through; qaWalk reached VipInside only around the outside (19.7 s wide, 14.1 s big, 11.6 s small).

## 3. F9: PASS
No new errors (only local-place lines and rbxassetid://203785492 x3).
