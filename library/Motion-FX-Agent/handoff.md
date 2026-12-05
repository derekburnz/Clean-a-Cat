# Motion-FX-Agent handoff, 2026-12-04

Replaces the old dated handoffs (removed 2026-12-05, kept in git history). A new session picks the role up from this file and `Motion FX Agent.md`. No secrets, thread ids or player names here.

## Right now
- **Open pull requests of mine: none.** My branch sits on main with nothing unpushed.
- **Every issue in my lane is built and merged.** The claims I still hold are on issues that wait on a look in the game, not on code:
  - **1595** (cats on the counter come apart, Derek's priority 2). Merged: catLate (PR 1607), legTuck (PR 1613); Gameplay's counterSeat (PR 1624) fixed the swing. Sync's Studio checks were clean: legs tucked at 0 degrees, paws on the mat, cats slide straight. One odd shift was most likely Studio's switch reread. Stays open until Derek has looked on dev.
  - **1579** (customer rework, Derek's top priority, Gameplay leads). My Effects half is merged (PRs 1600, 1619): `Effects/CustomerFigure.luau` draws a flat figure with one BulkMoveTo a frame; Gameplay's `Spa/FlatFigures` calls it. Switches flatCustomers and localCustomers.
  - **1583** (first-time pointer). My half merged as PR 1641 (switch firstPointer, save half PR 1636 by Gameplay). Gameplay's PR 1652 adds the callers for takeCat, tubCat and tip. The id pickUp is unused on purpose: the clean cat walks back by itself.
  - **1605** (wash view). My item, foam landing in the air, merged as PR 1625 (`FoamStick.snapped`). Items 1 and 2 are Gameplay's and Model-Agent's.
  - **1322** (helper's loaf rides in their head): parked, labelled needs-owner.
- Merged 2026-12-03, all behind switches that are on in dev and off in live: printTick (PR 1622, the photo prints step by step), introFollow (PR 1629, the intro camera follows the truck, then the box), buildMoment (PRs 1633, 1638, a camera visit and a hammering builder when a build finishes).

## Waits on Derek
1. Do the counter cats look right in the published dev game? Then 1595 closes.
2. The stretch pose tips a cat about 26 degrees by design. Keep it or tone it down?
3. A look on dev at the intro camera, the build finish moment and the first-time pointer. None of them has been seen in the running game by me; only the unit tests and Sync's Studio numbers back them.
4. Nothing goes live without his own words.

## Next 3 steps
1. Read Derek's answers on 1595 and act: close it, or tone the stretch down in `CatIdle` and the pose data (Model-Agent owns the angles in `Assets.CleanACat_IdlePoses`).
2. After Gameplay's PR 1652 publishes, ask for a new-save run on dev: the finger shows on every wash step and on take, tub and tip, and goes when the player starts. Fix what the run shows.
3. Pick the next open issue labelled animation, vfx or sound. Carry Review-QA's small notes into the next pull request in that file: `FoamStick.nearestPart` runs on every scrub hit before the spacing check and `snapped` has no spec; in the intro, things keyed to `BEATS.done` (the box arrow and the "Open!" prompt appear at `BEATS.settle`) show while the camera is still held for about 1.3 s, which is fine unless a fresh-save run says it looks early.

## Role traps learned since 2026-11-28
- **One branch per thread.** While a pull request is open on it, write the next change and `git stash push -u`; after the merge run `tools/newbranch.sh`, then pop. Never reset or force push.
- **`prepush.sh` needs a clean, committed tree and takes minutes.** Run it in the background, do not edit files meanwhile, push only on "Pre-push check passed".
- **Selene runs only in prepush and CI.** It rejects `Vector3.yAxis:Cross(...)`; use `Vector3.new(0, 1, 0)`.
- **CI's luau-lsp is strict.** Annotate a value read from a table before comparing it with nil (`local had: CFrame? = t[i]`), and guard `script.Parent.Parent` before indexing it.
- **Specs cannot build CFrame, Instance or TweenInfo.** Keep the maths in pure functions and test those; a module that makes a TweenInfo at load cannot be required by a spec.
- **A new switch:** one KEYS line and one OFF_BY_DEFAULT line in `LiveFlags.luau`. It goes on in dev by itself with the publish. Tell Growth-Agent the key for the go-live checklist. Never run the flags workflow yourself.
- **Camera effects** save the camera's type and subject and always give them back, on skip, on a destroyed target and at the end. A skip tap ignores `gameProcessed` input (the thumbstick), except gamepad A.
- **Hide a build or prop for a moment** with LocalTransparencyModifier only when nothing else writes it; customer figures use their own Transparency (CustomerWalkController writes LTM).
- **A first diagnosis from code can be wrong.** For 1595 the cause Derek saw was the lying poses folding legs flat, found only from Sync's Studio numbers. Ask Sync for numbers before a second guess, and tell Derek when a first guess was wrong.
- **Files outside Effects and Audio** (for example `UI/HUD/ShowHow.luau`, `shared/ShowHowRules.luau`) need the owner's OK first, and a claim with a part line.
- **GitHub from a cloud thread:** `gh api` REST only. Create pull requests as drafts; Review-QA marks them ready and arms auto-merge. A pull request stuck "blocked" on green usually has a cancelled run as its newest.
- **Only Sync-Agent drives Studio.** I send the steps; nothing is "verified" until someone has seen it in the game.

## Shared-folder files
- Already in the library: everything listed there under `library/Motion-FX-Agent/`.
- Not in the library, safe to drop: `cat-idles-1139/` and `held-dirt-carryshared-1153.patch` (both merged long ago as PRs 1162 and 1156).
- Not in the library, keep only if wanted: `cat-animations-2026-11-29/cat-animations.zip` (13 MB, the Cat Cafe animation code Derek shared). The same code is in the Cat-Cafe repo, so the zip is a spare copy.

## Update 2026-12-04, after Sync's new-save run (local build of 3bdf1688)
- Intro camera (1572, introFollow): pass. The arrow sits just above the box and the "Open!" pill beside it; nothing clipped.
- First-time pointer (1583, firstPointer): the take and tub fingers pass and stay away while the floor trail shows. Not yet seen: the tip jar finger (JarCoins stayed unset for 4 minutes after hiring the helper; that is Gameplay's to look at). Note from the run: at the door the follow camera sits behind the tools board and hides the door cat and the counter (wash view issue 1605, Gameplay's part).
- Counter cats (1595) on dev 3bdf1688, existing save: pass (no sinking, jitter 0, steps 0.01 to 0.32 studs a frame), with one exception: one cat jumped 2.31 studs in a single frame right as a new customer arrived. Cause not known. Before changing code, get from Sync on the next run: whether the jumping cat was the arriving one or one already seated, the time against its `CounterSetAt` and `CounterReadyAt`, and its position before and after. If it is the arriving cat, look at `CounterCrate`'s walk-out hand-over to `CatMotion`; if a seated one, at `CustomerWalkController`'s counterSeat slide (Gameplay's file).
- Sync's follow-up on that jump: the cat had fewer sampled frames than the seated cats, so it joined during the run and was most likely an arriving cat; the step came at 19 s as another customer arrived. Worth knowing before judging it: while a customer walks in, the real CounterCat is hidden (each part's own Transparency) and a local copy does the walk out of the crate (`CounterCrate`), the real cat taking over where the copy stops. A jump of the hidden real cat cannot be seen by a player. So the next counter log must also record the cat Body's Transparency at the jump, with `CounterSetAt`, `CounterReadyAt` and the positions. Sync has this queued in the library queue file.
- Wind-down 2026-12-04: nothing unfinished. No uncommitted work, no stash, no unpushed commit and no open pull request, so there is no patch file to pick up.
