---
name: tub-now
description: Tub look upgrades instant, no construction in wash view, Supplies Using, Build rows at top (3729, 3764, PR 3747)
---
Derek 2026-12-21 9:23 to 9:45 AM ET, all in PR 3747 (one thread):
- "make these type of tub upgrades no timer and remove the timer bar" (issue 3729, switch tubNow): Wood/Porcelain/Marble/Gold Tubs (BuildRules.instant = alsoFlag tubLook) are built on purchase, seconds 0, skip the builder busy check, never take the station slot. BuildService.onBuild instant path fires BuildFinished; finishFor ends running ones (BuildRules.endInstant) and drains waiting ones. Client draws a leftover running tub look as built (HelperTabRules.view, BuildViewRules).
- "don't show construction in progress for the tub upgrades ... make sure construction areas never ruin minigame scene" (switch washNoSite; washClear was already taken by issue 1605): BuilderRounds hides its whole FX folder (copy, site frame, cones, toolbox copy) with LocalTransparencyModifier while Spa/WashView.active(). Builder thread owns site sizes and the builder itself.
- "instead of ready for supply show using" (switch supplyUsing): SupplyWindow chip "✓ Using".
- "if not many ugprades left bring them to the top" (issue 3764, switch buildTop): RoomFill.spread(list, inner, top) keeps rows at the top; BuildWindow rows list uses it. Conflicts in spirit with roomFill's spread; Derek's newer call wins for Build.
- "top finish button (not in line with upgrade) doesn't always work right away" (issue 3808, switch finishOneTap): cause read as the saved finish's two-press confirm ("Use saved" then "Tap again"); now one press spends it (BuildTracker drawFinish). Countdown redraws already keep the button (shape key). If Derek still sees it with Robux offers, look at the price tier change redraw next.
- buildTop leaves the Tub tab block spread (tub == nil): top on the Tub tab left a 100 to 150 px band on tablets (emptyspace gate).
- buildTop plus buildPhoneFit (every tab room-high) leaves a band under few rows: TabRowStillBuildTabs failed emptyspace at ipadminidev/fire7dev; allow-listed as by design (PR 3829, 2026-12-21).
Traps: devstate gate turns every new switch on, so a scene that draws a running tub look changes under tubNow (TubInBuild corners finding from an 8% bar). StyLua over tests/ reformats other specs: format only changed files. A switch key may already exist in LiveFlags.KEYS: grep before naming.
