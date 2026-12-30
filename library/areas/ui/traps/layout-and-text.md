# UI traps: layout, text, lists and windows

Read when you lay out or resize a window, a list, a card or text. Add a new trap on the page it fits, and only if a thread would trip on it again.

**Roblox basics that surprise**
- **A UIGradient on a TextLabel or TextButton tints the text.** Put the letter on a child label.
- **`Active = true` on a Frame does not block buttons under it.** Use a blank sink button.
- **`AbsolutePosition` is below the top inset,** even when the gui ignores it. Add the inset for anything placed from a world position.
- **`ScreenInsets = None` puts text under the notch.**
- **Scroll canvas numbers are on-screen pixels** under a UIScale. An opening window pops from 85% to full size, so a list scrolled as it opens ends short (issue 4752: 140 px on a phone). Hold the place until the list's drawn size stands still (`ScrollPlace.hold` in `UI/ScrollPlace`, or `scrollTo` in `UI/ShopPage`). The gate's shim counts the same way (issue 5343); `UIShim.canvasInScreenPx = false` gives design px, to prove a list works in both. To know a list's end, use `UI/ScrollEnd`, never a sum with `CanvasPosition` (issue 5336).
- **A growing TextBox in a ScrollingFrame stops growing** (issue 5033, seen in Studio, not in the gate). With `AutomaticCanvasSize` on the frame and `AutomaticSize` on the box, lines past the frame's height show nowhere. Give the box a fixed tall height and set `CanvasSize` from its `TextBounds` (`keepLineSeen` in `UI/FeedbackCard`).
- **SurfaceGui axes differ from the part's.** On a default part's Top face the canvas top left is the part's (-X, +Z) corner, canvas +X runs along -Z and +Y along +X. Probe before drawing.
- **A board's SurfaceGui in the world is not under the PlayerGui,** so `warmTheme` never recolours it and `Kit.INK` stays purple. Give world board text the warm ink itself (`UI/BoardReadView`, issue 3315). Three rows is what reads from a walk away on the What's new board (5.4 by 5 studs).

**Text size**
- **`Kit.minText`'s floor is screen pixels** (issues 3888, 4517). A UIScale does not scale it: a bare 19 draws at 19 px on a phone, a third too large for its box. Switch `textFloorTrue` sets it for the screen with `Kit.floorPx()` (14 on a phone, 19 at 1280 x 720, 25 at 1920 x 1080); give a floor of your own that number too. The gate counts it the same way.
  - In a tight box use `Kit.shrinkToFit` or `UI/SmallFit`. Call `SmallFit.keep` before you set the words (issue 4615): `TextInkPlugs` copies the size floor when the words change, so a later call leaves copies at 19 px behind words of 14.
- **`TextWrapped = false` turns `TextScaled` off** (measured, issue 4861): the words then stand at their `TextSize` and are cut or run out of their box. Turning `TextScaled` on turns `TextWrapped` on. So never write `TextWrapped = false` after `Kit.shrinkToFit`; to stop a label shrinking, write only that, and give it a `TextSize` of its own: without one its words stand tiny at Roblox's default (the free pet sign's "Claim"), which `cut` fails too.
  - Shrunk words take the largest size that fits with no word broken. One line needs a box less than twice the text floor tall, or a long name may take two.
  - At the floor Roblox leaves out the last word with no "...", or breaks a lone word. `TextFits` reads true for a broken one. The gate's `cut` check fails both.
- **Roblox's bigger text setting adds screen pixels, it does not multiply** (measured, issue 4512): Large 4, Larger 10, Largest 14, after every UIScale. Words of 14 px double on a phone and hide the picture they stand on.
  - `TextBounds` knows it. `TextSize` and `TextService:GetTextSize` do not. Never divide a TextSize by `Comfort.textScale()`.
  - Words on or beside a picture: `TextRoom.hold(piece)`. A count in a dot or sticker: `Kit.keepSmall(label, size)`. A box sized round words: `Kit.drawnSize(size)`.
  - The player can change it with a window open (issue 4673): a new window calls `Window.onTextSize(layer, redraw)`, and one that keeps its drawing has `Comfort.textAdded()` in its key. `Kit.keepSmall` follows by itself. Scenes `TextSizeTurn*`.
  - Gate size: `a06bigdev`.
- **A wrapped label grown by AutomaticSize can flip a fitted window between two scales** (gate `jitter`, issue 2815). Give the text a height in design px from `TextService:GetTextSize` with about 1.2 slack.
- **Short screens (705 x 338):** tighten rows to the tap size plus 2 and put secondary lines inline before you cut content.
- **After a phone turns, a window keeps the width it chose.** Run its fit again on resize.

**Outlines**
- **A Border outline draws outside its piece** (issue 3306), so a ringed row runs over its neighbours. In a tight row draw the ring as a filled shape with the fill shape inside it (`BoardScreen` rimmed, switch `boardTidy`).
- **A list cuts the outline of a card at its edge** (`strokeclip`). Put the card in a holder with a few px of room on every side. It may show only in the full gate run, after another scene changed the state (PR 2679).
- Size a centred row of fixed cards from the list's real inside, less both UIPadding sides (issue 2801).
- A list that `windowBig` grows ends exactly at its last row, so give that row's outline bottom room inside the list: a UIPadding on the list's inside frame (issue 3253).
- **A thicker text outline does not fill a letter's hole,** it makes the light dot bigger. Switch `inkPlugs` (`UI/TextInkPlugs`, issue 2715) fills holes for every text outline. Its copies are TextLabel children of the words, so find a button's words by name, not by class.
- **Switch an outline that comes and goes off, do not destroy it** (issue 4109, prices as dark blobs). Give such words one `UIStroke` of their own and toggle `Enabled`, as `ShortLook.words` does. The gate's pictures do not draw the plugs, so a scene reads their colour (`uigate-scenes/SupplyPriceInk.luau`).

**Windows that grow**
- **A window that sits small on a phone goes in `shared/PhoneFillRules.luau`** (switch `phoneFill`, issue 3239). Its redraw asks `Window.phoneWidth` for a wider card, and `Window` draws it up to 1.4 times larger. The scene `PhoneFill` fails a listed window under its least share of the phone's width.
- Its scale is then no longer `Kit.screenScale()`: words sized in screen px go through `Kit.shrinkToFit`.
- A window in a tab group must not grow, because its tabs share one scale.
- **A UIScale on a row inside a list resizes the whole card** (reward pop-ups that twitched, issue 4757). The list lays the scaled size out, so a word that lands at 1.6 blew a 326 px card up to 498 px for a third of a second. Give the row a frame of its own size and scale the word inside it. The same for numbers that count up in centred words (they push the line sideways) and a button that comes late (open its room smoothly). Scene `PopSteady` measures a pop-up on every frame.
- **The screen can be 1 x 1 for the first seconds after a join** (`camera.ViewportSize`, issue 4757): a card planned from it put one word on each line and ran off a phone, and `Kit.screenScale` gives its floor. Anything that can show by itself after a join waits for `PopSteadyRules.known(size)`, or plans with `PopSteadyRules.screen(size)`. Scenes `PopSteadyEarly` and `PopSteadyEarlyNotice` set the size to 1 x 1 by hand.
- **Set line breaks need `TextWrapped = false`** (issue 4757). Under a card that grows in, Roblox's bigger text does not shrink with it, so a wrapped line broke again on the way in.
- **A row grown with a UIScale loses word room and gets a thicker outline** (Pets slot bars, issue 4146). Cap the growth by the row's width (`PetEvenRules.barMost`), lay the words out for a little less than the width divided by the scale, and divide the row's own outline by the scale. No gate finding showed the cut words.
- A tile sized after it is drawn must be in the tile cache's signature, or it stays grown when the switch goes off.

**A list that moves 1 to 3 px as its window opens** (issue 3868)
- It is a size read at the wrong moment. Fix the moment, do not widen the scene's slack.
- A size divided by the open's pop comes back a hair off a whole number. Use `ceil` or `floor` with `WIDE_NOISE`, also for room left around the card (issue 4261).
- The tab row is built after the window is first placed; `Window.tabsComing` keeps its room. Room `windowBig` gave a list is still room for the tab's fill (`heldBare`).
- Trace every pass of `keepOnScreen` over 24 opens at `a06dev` (scene `WindowSteadyPopPetsTimes`).
- A scene that passes after others can fail alone. The window's book (`keepAgain`) puts the height back only when the width asked is the same, and a first open asks two widths.

**Lists and what stands beside or under them** (the Pets window)
- **`Window`'s placement changes one list only** (issue 3880): the tallest when it trims (`windowRoom`), the one with the most rows out of sight when it grows (`windowBig`). Size a second list from set heights, mark it `Window.FOLLOWS_ATTR` and follow the first list's `Size` signal (`followSlots` in `PetsWindow`).
- Rows that `RoomFill.spread` laid over a list stay spread for a frame and push the last row out of view (`loadsin`). Spread with `top = true` while rows are out of sight.
- **A grid makes every tile as tall as the tallest one** (issue 3895). For rows of their own heights use `PetRowsRules.rows`, take the `UIGridLayout` out (`Parent = nil`), set each tile's `Position` and `Size`, and set the list's `CanvasSize` by hand. `Window`'s placement reads the canvas when a list has no layout. Keep the grid on a short screen.
- **Pieces laid to a list's foot are laid again when its `Size` changes** (issue 3895). Placement trims or grows the list after the redraw. Hook the `Size` signal (`rowsFollow` in `PetsWindow`), with a scene that changes the height by hand (`PetsRowsFollow`).
- Such a scene leaves `tabFill` and `roomFill` off and does nothing in dev's switch state. Why: a height changed by hand sets off the window's fill loop, and the room it kept (`FillSpare`) moved the next file's scene.
- **Tell the window what stands of a fill once placement trimmed the list** (issue 4071, `keepFill` in `PetsWindow`, scene `PetsCrateBesideSteady`). `Window` counts a trimmed fill as drawn, so the card reads as shorter than it stands. `Window.forget()` does not clear `FillSpare`.
- After a Pets window change, run every Pets scene in order at the phone dev sizes too, not only the tablets.
