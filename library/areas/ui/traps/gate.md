# UI traps: the UI gate and its scenes

Read when you add or change a gate scene, or when a gate finding does not match the real game. Add a new trap on the page it fits, and only if a thread would trip on it again.

**The gate is not a real device**
- **It draws text smaller.** In Studio at 667 x 375 tab words are about 15% wider and rows a few px taller (issue 2483). Measure words with about 1.2 on top before you decide they fit. The check `cardfit` fails a card past the bottom; switch `windowRoom` trims the list of one that still is.
- **It cannot load asset images,** so a real picture draws blank. Do not "fix" a blank that is a real id.
- **A label nobody wrote on says "Label"** on a device (a button "Button", a box "TextBox"). The gate shows it since issue 5166 and fails it as `unwritten`. Give a label that may stay empty `Text = ""` where it is made.
- **Its phone is 844 px wide.** Studio's iPhone 14 view is 749 x 388 and a Galaxy A06's is 705 x 338, so a piece placed beside a card can have no room there (issue 3212). Run such a scene at `a06dev` and `smallphonedev` too, and make it fail when the piece is missing, not only when it overlaps.
- **The dev-state gate has every dev switch on.** Normal CI does not, so a new HUD button can overflow only there.

**A notch phone held sideways** (gate size `notchphone`, issue 2275)
- It keeps 47 px at each side out of the safe area, and Roblox cuts off what a ScreenGui draws there.
- Size a window from its layer's `AbsoluteSize.X`, not `camera.ViewportSize.X`: `Kit.screenWidth(scale, window.layer)` when its width grows with what it holds. One of a set width is narrower than the room already (27 menu views measured, issue 4800).
- A full screen cover (fade, wipe, dim) gets `ScreenInsets = None`, so it leaves no bar at the sides, and holds no button near its edges.

**A scene hands its window back as it found it** (issue 3895)
- Every gate scene shares one client. A window opened under `windowFit` and `tabFrame` keeps its frame height and scroll, and the next file's scene then draws it too tall.
- In `close`: set the card's `Size` Y offset to 0 and each list's `CanvasPosition` to zero, then call `Window.forget()`. Copy `tidy` in `uigate-scenes/PetRows.luau`.
- To find such a leak, run the two scenes as a pair, then halve the first file's switch list.
- A file's `close` runs after every scene of the gate, not only its own. Put anything that draws or fills a window (`h.storeTabsState`) behind a `shown` flag the scene sets, or the Shop grows up into the coin pill in scenes that never asked for it (issue 4705). Copy `uigate-scenes/TapOutBack.luau`. The leak shows at sizes without dev's switches, so run `HudQuickTabs` at `notchphone` after adding a Shop scene.

**A moment shorter than 2.5 s is gone when the gate looks** (issue 3886)
- The gate looks 2.5 s after a scene's code ends. Start the moment with `task.delay` so it is half way then, and check its pieces in a second `task.delay` just before. Copy `fuseAt` in `FuseCheer.luau`. An error in a delayed thread is counted like any other.
- A see-through sheet over a window's lists fails `coverpic`. Make the sheet solid, in the window's own colour.
- Put the moment's words inside the sheet, as its children. Why: the gate lets a word lie on a picture only when an opaque parent of the word covers the picture. Words beside the sheet passed at 16 sizes and failed on two tablets.

**Words at the largest text size are checked at rest** (issue 4705)
- The px Roblox adds do not shrink with a window's opening pop, so words are wider beside their button for a few frames. Advance 3 s before you compare sizes or places at `a06bigdev` and `phonecomfort`.
- A scene that is red in the full check and passes alone: take its part's list from `node uigate.mjs --names --plan`, and run it with the few scenes just before it, or with the ones that touch the same window or the text size.

**A controller a scene started keeps listening** (issue 4837)
- A fresh copy started in one scene hears the remotes the next scene fires, and draws there too. Tie what it needs to its own scene, as `start` in `uigate-scenes/TripStand.luau` ties the check-in, so it goes quiet afterwards.
- One that reports to the server parks at the missing remote, inside whatever called it: ShopTrack's stopped the Shop's own close half way, and the next scene's Shop opened on the wrong tab (issue 4890). Let it hear only while its scene runs, as `sentIn` in `uigate-scenes/ShopTrack.luau` does. A folder or remote a scene makes goes away with it too.

**A scene that turns off a switch dev has on** writes the attribute itself: `h.flag(name, false)` does nothing for a pinned switch. When a new switch replaces a page, its old scenes turn that switch off and the new page gets its own.

**A scene of Suds's like card sets the goal card first** (issue 4110)
- Under dev's switches (`calmCards`, `likeOneX`) the like card stands under the goal card at the top right, and at the bottom middle when that would end too low.
- With no goal card (`setGuide`) the scene passed while the live game had the card under the Teleport Spa button. Set the guide as `uigate-scenes/SpaClearCard.luau` does.
- **A check that looks for words on the screen reads over line breaks** (issue 4757). `popSteady` sets a notice's and a pop-up's line breaks in `Text`, so "Quest done" can be "Quest\ndone" at the largest text. Search `string.gsub(item.Text, "%s+", " ")`; a search for words that must not show would miss them quietly.
- **A "built N pieces" scene counts the whole screen** (issue 4876). `UIShim.made` counts every piece the game makes, not only the window's. When such a scene fails in the full check and passes alone, run it after the scenes before it in its part (`node uigate.mjs --names --plan`) and record what is made: MarketKeep went red over the HUD's 2x coins price, and the waste was real.

**A scene that writes a property and checks what the game made of it waits a frame first** (issue 4890)
- The game may gather one step's writes and draw once, as `inkSteady` does for button outlines. Call `UIShim.advance(0.02)` after the write, then look. Copy `SettingsFeedbackResetInkHide` in `uigate-scenes.luau`.
