# Studio checks on main 9f9e0ae (2026-12-06)

Local rojo build of main 9f9e0ae. The switches were on through the QA plugin, held off: the usual hold list plus coinOffer. Nothing was saved or published and nothing was bought. Studio closed at 21:16 UTC.

## counterHop line step (issue 1840): FAIL

This log is the per-frame Y of each counter cat (CounterCat pivot) while the line stepped down one spot, with Y and X shown as `Y/X`. The cat at rest sits at 3.15, its loaf pose.

```
Pip:  3.15 3.15 3.15 3.15 3.09 3.09 3.32 3.10 3.10 3.12 3.14 3.18 ... 3.82 3.78 3.92 3.61 ... 3.19 3.40 3.16 3.16 3.15 3.15 3.15 3.38 3.15
Bea:  3.15 3.15 3.15 3.15 2.92 2.92 3.15 2.93 2.94 2.95 2.98 ... 3.74 3.72 3.88 3.57 ... 3.19 3.40 3.16 3.15 3.15 3.15 3.15 3.38 3.15
Juno: 3.15 3.15 3.15 3.15 2.92 2.92 3.15 2.93 2.94 2.97 ... 3.74 3.70 3.61 3.74 3.43 ... 3.16 3.38 3.15
```

- At the start of a step the cat drops 0.23 studs, from 3.15 to 2.92. It springs back for one frame, then starts its hop from 2.93, so it begins 0.23 low.
- During and after the hop a single frame still jumps up by 0.16 to 0.23 studs, at the hop top, at the landing and once after it lands. That is the loaf offset flickering in on CatMotion's steps.
- The hop itself works: it lifts 0.6 to 0.8 studs, eases in and out, and nothing jumps sideways.

## Leavers (issue 1723): PASS for the case seen

Two leavers were logged, Sunny and Mo. Each walked from the pickup spot at x -5.6 out to x -12.8 along the counter, away from the line. The closest they came to a waiting customer was 4.0 studs, and that was at the start. No one stood in their way, so the "back round" case never came up.

## helperPetFollow (issue 1861): PASS

Clover was placed on Jo's slot Jo1. Jo made one fetch of up to 36 studs, to the counter and back. All 59 samples away from the stand kept the pet 3.3 to 3.9 studs behind her, with the pet's Y between 0.50 and 0.58, on the floor. When she came back the pet went to its exact old spot (-18.6, 0.9).

## buildSite (issue 1865): PASS for SecondTub; Garden props sit behind the wall

- SecondTub: 2 cones, a stack of planks and the post-and-beam frame all show at the build (see `1865-buildSite-secondtub-frame-cone-planks.jpg`).
- The builder changes tool at each spot: hammer, then saw, then paint brush. Every part of the tool in use stays 0.20 to 0.30 studs from the bottom of his right arm, so it is in his hand and not floating.
- The props are the PH_ placeholders, because Model-Agent's Cone, Planks, Saw and PaintBrush are not in Assets yet.
- Garden: the builder works inside the spa facing the back wall. The cones and planks sit at z 6.3, behind the wall band (a ray from him to every prop hits CleanACat_Area_SpaPlotBig_Bands), so the player inside sees him working at a bare wall. See `1865-garden-builder-inside-props-outside.jpg`.
- In the Garden build he used only the hammer and the saw, because one flank is dropped by the wall.

## PR 1903

- **pickTool (with stepOrder): PASS.** The tool row showed sponge and brush. A wrong tap on the sponge wiggled it 9 px left and right. Brushing the cat before tapping the brush did nothing, and the bar only showed, at 0%, after the tap. The brush is the last hand step, as planned. The test hook still finishes a step with no pick (expected for a hook).
- **bowTableSeen: PASS.** At desktop, phone (iphone_7, 667x375) and tablet (iPad 10th gen) sizes, the table and the outlined bow are in view on the left, and neither hides the cat. At desktop and tablet sizes the bow hangs in the air beside the table, not on it. The paw hint covers part of the cat's face at the bow step.
- **tubTapFar: PASS.** The tap is at the back left of the tub, on the far side from the wash camera. The cat, the camera and the bows are where they were. I ran three whole washes with it on.
- **joinQuiet:**
  - Fresh save: the opening ("1/3 Open the box", the gold arrow, then "2/3 Pick him up") still runs.
  - Old save, simulated locally (playSeconds 3600, stars 40): MetSteps was `bow,brush,photo,scrub,takeCat,tubCat` and BubblesSeen was `openSpa,firstCustomer`. There was no "Take the cat" finger and no Suds card.
  - That pass needed the local save load held back 3 s. Without it, the save loaded before MetService and BubbleService connected to `DataService.onLoaded`, so quiet() never ran and the finger and card showed (`1903-joinQuiet-oldsave-race-finger-shows.png`). Main.server starts the services in task.spawn in dictionary order, so any service that only listens to onLoaded can miss a save that loads first. On dev a real DataStore load yields, so this is unlikely there, but it is not guarded.
  - I did not join with Derek's save on dev, because any join writes to that save (play time, last seen).
