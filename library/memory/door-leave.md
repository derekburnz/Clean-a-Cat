---
name: door-leave
description: Waiting owners stand up and leave through the door, fade outside (issue 3739, doorLeave, PR 3763)
---
- Derek 2026-12-21 9:30 AM ET: "make sitting customers stand up and walk out door then fade out not walk out through wall".
- Cause: every waiting owner exit went through OwnerPickup.walkOff -> CustomerLeave.walkOff (quarter turn, 2.6 s sideways walk, fade), which in the walk-in room crosses the front wall.
- Build (switch doorLeave): shared/DoorLeaveRules (path: out to a lane 5 studs inside the front wall, or keep depth if deeper; along to SpaLayout.DOOR_SPOT; 5 studs out; 4.5 studs/s; fade only on the last leg). OwnerPickup.doorOut: clears OwnerSeat, 0.6 s stand-up pause if seated, walks via put() (FlatFigures draws legs), fades all BaseParts and Decals of the copy, destroys. Only walk-in room, on own plot, flat figures; else old walkOff.
- Callers clear OwnerSeat before walkOff, so walkOff(copy, sat) carries whether they were seated.
- Traps: the spec runner has no CFrame (CFrame.lookAt is nil): keep pure rules on Vector3. Spec requires must be game:GetService("ReplicatedStorage").Shared.X each time (a local Shared fails strict types).
- Derek 2026-12-21 9:48 AM: "customers still coming in through wall ... sometimes". Same PR, switch doorWalk. Cause: FigureService step up sent the walk from the figure's pivot; a device-built record has none, so it used the new mat (inside), doorVia was nil and a customer still outside walked straight through the wall. Fix: step up from standsAt (here). Plus WalkRules.route(..., into) steps DOOR_STEP square before/after the doorway (INTO_ATTRIBUTE set by sendWalk). linechecks.mjs passed.
- Not seen in Studio: Derek or Sync to watch on dev with seats built.
