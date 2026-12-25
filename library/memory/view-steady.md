---
name: view-steady
description: Wash camera shifting after a click (issue 4011, viewSteady, PR 4057): causes, fix, gate scene, traps
---
- Derek on dev 2026-12-22 5:25 PM ET: "sometimes camera slightly moved to side when clicked". His call is on vault wash-loop. Issue 4011, switch viewSteady, PR 4057. Not reproduced (no Studio from the cloud): causes found from the code.
- Fact that narrows any later camera report: during a wash only Effects/WashCamera writes the camera, and its resting shot changes only through WashView.frame (ScrubController startCat on CatReady, seatAt for stations, the visit's end) and WashView.closeUp (claw step). Nothing re-frames in the scrub, foam, rinse, brush, dry, perfume, bow or photo. The tub cat takes no idle poses (no Idle mark), so only turnBy moves his pivot.
- Causes:
  - Claw step (likely what he saw): the shake that ends the step before turns the cat back over 0.5 s (TURN_TWEEN), shakeQuick opens the claws 0.2 s into it, so clawFrame framed claws a third of the way round and washFinal's retake slid the camera over about 0.5 s later. Needs a turned cat (washSides, foamTurn, turnClean) and the claw step (dirtSteps). CatMotion.atRest undoes poses, not the turn.
  - Way in: the glide aims at the empty tub's shot (7.2 studs); the cat's own shot is 8.7 to 10.7 studs out and, on a window narrower than 16:9, panned right up to 1.5 studs (toolTableRight), so the camera moved again on CatReady.
  - The wide shot was re-measured from the cat as he stood (foam parts are in his model, the box centre is off his pivot), and the visit's end steered to the empty shot before the glide out.
- Fix (switch on): Effects/SteadyView (pure: same, waits, look). ScrubController.clawFrame holds the step's first close-up while turningCat is the cat; clawFollow asks each frame; taken after 3 quiet frames, 1.5 s at most. WashView.shotFor keeps a cat's wide shot for his whole wash (same spot, same screen size) and the last cat's for an empty spot; frame and closeUp skip a shot that is the same view (0.15 studs, 0.5 degrees) as the one last sent (aimed).
- Limits: the first wash of a session still moves once when the cat sits down (no kept shot yet). A turn that starts in the one frame between two queued turns is not waited for. Not seen in Studio. If Derek still sees a shift, ask which step and whether his window is 16:9.
- Checks: spec SteadyView.spec (claw wait played frame by frame); gate scenes ViewSteadyWash and ViewSteadyOff run the real Spa/WashView with WashCamera.enter swapped for a recorder (the gate shim has no BindToRenderStep, so the real camera cannot run there; world-shim gives CFrame and GetBoundingBox).
- Traps:
  - Gate dev sizes (the *dev profiles) pin every switch dev has on: h.flag(name, false) does nothing there. A scene that checks the off state must return when LiveFlags.isOn still says on. My first --screens run went red on six dev sizes for this.
  - prepush --screens took about 30 min in the cloud (screen check alone 19.6 min). After fixing only a scene file: re-run that scene on the failed sizes (node uigate.mjs --profile <size> --scene A,B, about 20 s each), then plain prepush for the pass line, and say so on the PR.
  - WashView already has a module table named held; a new local of that name shadows it.
  - No check runs the real ScrubController; keep its new logic in a pure module and play it in a spec.
