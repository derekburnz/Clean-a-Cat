# UI traps: the HUD, joining, arrows and what opens when

Read for the HUD, the loading screen, guide arrows, or a window that opens during another moment. Add a new trap on the page it fits, and only if a thread would trip on it again.

**State you can misread**
- **The player attribute `CarryCat` is not "a cat in the arms".** It is `door` whenever the next customer's cat waits at the counter, so `~= nil` is true in nearly every running spa. Compare with `CarryRules.ARMS`. The mistake shut every town ring (issue 3309) and hid the Spa button in town (issue 3885).
- **A first session is one where the first-wash mark read false** (`HudStagedRules.byPlay`), not one where it is not set yet. `firstCalm` holds the HUD for a moment on every join until the save loads, so anything hung on that release ran for returning players too (issue 3997). Play the join both ways in a gate scene, as `JoinFast.luau` does: not set then true, and not set, false, true.
- **The save being in is not the join being in** (issue 4555). `Visits` is set before the server sends the coins, builds and quests. What waits for the join asks `UI/JoinReady`; the server's `JoinSent` comes last. Start a limit when its wait starts and count frames, because a slow device has used up a limit that runs from the client's start.
- **A window that opens over a cutscene or another window** waits for calm, not only for "no window open".

**Arrows**
- **A new pointing arrow takes its turn and place from `UI/ArrowRoom` and `shared/ArrowClearRules`** (switch `arrowClear`, issue 3884). One shows at a time, clear of buttons and words, never on a paid offer. A new paid HUD offer adds its frame's name to `PAID` there.
- To prove such a scene fails with the switch off, use a plain size. The dev-state sizes keep every switch on.
- **Always call `point(target, who)` with the guide's name** from `shared/ArrowHoldRules` (switch `arrowHold`, issue 4300). Guides share one arrow (`UI/GuideArrow`), and one that calls `point(nil)` while it waits makes another's arrow blink. A new guide adds itself to `ORDER` there.
- **Every arrow is shown with two answers,** `{ can = ..., done = ... }` (`shared/ArrowGateRules`, switch `arrowGate`, issue 4607). Before, each new guide forgot a case and its arrow stayed after the task, or pointed at what could not be done yet.
  - Show it through `UI/GuideArrow`, `Spa/FloorTrail`, `Effects/PickupPointer` or `Spa/TapArrow`. Use `during(fn)` when the task is there for as long as one fact is true.
  - Read the fact the task ends on, not a timer. The drawer takes the arrow down when either answer says so and never brings it back: the guide shows it again.
  - For a goal's window ask `UI/GoalDo.waits(id)`. A new goal that can have nothing to do adds its line to `shared/GoalDoRules`.
  - End your own floor arrow with `FloorTrail.hideOwn(spot)`. The trail is shared, and `hide()` takes another guide's.
- **An arrow whose target moved points at nothing.** After a UI change near the start, run the tutorial again on a phone.

**Pictures and the loading screen**
- **`ImageLabel.IsLoaded` turns true with no changed signal** (issues 3999, 3882). Wait for a picture with `Icons.whenIn(label, fn)` or look at it each frame, never with `GetPropertyChangedSignal`.
- The gate's shim is as silent, and `UIShim.latePictures(true)` makes every picture read "not in" until the scene writes it (`HudReady.luau`, `HudReadyLands`). A scene that calls the code's own look by hand proves nothing about when a device calls it.
- **The loading screen never follows `ContentProvider.RequestQueueSize`** (issue 3997). The street's downloads keep refilling it, so the percent sat until its time cap. Wait for named things, each with a cap: the save, `game:IsLoaded()`, the HUD's pictures.
- **Skip must end what the loading screen covers** (issue 4178). The HUD's buttons hide until their pictures are in (`PictureReady.held`, up to 10 s), so a Skip left a game with no buttons. For anything new the screen waits for, check what a player sees who skips at once (`PictureReady.skip`, scene `SkipNow.luau`).
- **`ContentProvider:PreloadAsync` goes ahead of the world's own downloads.** A big preload at join waits for `PreloadRules.worldHad`.

**The Build window's rows** (issue 4023)
- With `buildNow` on, `retext` skips rows that are not drawn. Before, it gave up on the first row of another tab and every row was drawn again each second, so a press could be lost.
- A line that is not the row's own words (the Spa Level card's "Next:") stays out of `drawnSays`, or the tick blanks it.
