# Issue 1195 per-part door overlap check, sha fd3b241a (2026-11-29)

Same unsaved place as the 1197 run (fd3b241a, includes 1196). Seeds Jo/Sam/Lou. Back door is the locked version (Garden not seeded); its post sits where the open door's does.

Method (server, Plot1): for every BasePart of Workers.Sam and Workers.Lou (WashStand models and their _Water, _Foam, _Barrier, _Decor children; staff and worker cats excluded), workspace:GetPartBoundsInBox with that part's own CFrame and Size. Include list: every BasePart under Stations.BackDoor plus Stations.VipDoorFill.CleanACat_Area_VipDoorFill (95 door parts).

## Results: no overlap on any layout
- Wide: ~200 stand parts, 0 hits.
- Big: 114 stand parts, 0 hits.
- Small: 114 stand parts, 0 hits.
The "touching" in the 1196 report came from whole-stand bounding boxes; part by part nothing reaches a door post or the VIP fill. No new console errors.
