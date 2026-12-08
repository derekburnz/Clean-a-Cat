# Studio report: issue 1172 Shop buttons, lick pose and helper stations, main 1559ff10 (2026-11-29)

Setup: unsaved local place CleanACat_q1559ff1.rbxl. Every OFF_BY_DEFAULT switch is on except the six excluded, so launchSale, shopRevamp and catIdles are on.

## Issue 1172 (PR 1173): PASS on 1 to 3, line 4 not tested
1. iphone_7 at default text size: the struck price now stacks above the sale price, both inside the green.
   - Second Builder: button y 125 to 169, struck 299 at y 128 to 147, 149 Robux at y 147 to 166.
   - Extra Worker and the 2nd pet slot: struck 249 above 124 Robux, inside a button of y 226 to 270.
2. Golden Sponge stays on one row: 99 at x 527 to 545 and 49 Robux at x 551 to 623, inside a button of x 524 to 627.
3. iphone_13 is unchanged from the 0d564b9 run.
4. Largest text: not tested. PreferredTextSize is read-only from scripts, and screen control is not available.

Console: no new errors.

Pictures on the PC, in Clean-a-Cat-captures\2026-11-29\issue-1172-shop\:
- iphone7-shop-default-text.jpg
- iphone13-shop-default-text.jpg

## Lick pose: not seen, so not compared
- Lick is a sit-body pose, and CatIdle.choices only offers poses that match the model's body.
- Counter and carrier cats use the standing (walk) models. They only get stand, loaf, sleep or stretch, so they can never lick.
- Only sit-model cats can lick: stand cats waiting for a helper, and hotel cats.
- I watched about 2 minutes: 3 counter, 5 carrier and 2 stand cats.
  - The highest front-leg angle was 60 degrees (loaf or sleep). Lick raises LegF1 about 129 degrees.
  - Stand cats stayed at 0 degrees. Each was marked only a few seconds before its helper fetched it.
- No hotel was on this save.
- The reference is saved on the PC as Clean-a-Cat-captures\2026-11-29\lick-pose\reference-lick_Tux.png.

## Helper stations (for Motion-FX)
- No helper uses the starter tub. Each has its own stand under Workspace.SpaPlots.Plot1.Workers.<Name>:
  - Jo: CleanACat_Station_WashStandJo, pivot (-22.5, 0.5, 2.5).
  - Sam: CleanACat_Station_WashStandSam, pivot (1.0, 0.5, 2.5).
  - Lou: CleanACat_Station_WashStandLou, pivot (-5.0, 0.5, 2.5).
- Each stand has a WorkerSpot. It is an Attachment on the 0.85 x 3.9 x 3.9 base part:
  - Jo's WorkerSpot is at (-24.53, 0.50, 1.55); Jo's pivot is (-24.44, 0.51, 1.56).
  - Sam's is at (-1.03, 0.50, 1.55); Sam's pivot is (-0.90, 0.51, 1.56).
  - Lou's is at (-7.03, 0.50, 1.55); Lou's pivot is (-6.94, 0.51, 1.56).
- So each helper stands on its WorkerSpot, about 2 studs behind the stand's centre.
- The built tubs (Stations.SecondTub, ThirdTub and FourthTub) are not used by helpers.
