---
name: ui-and-look
description: Derek's calls on HUD, windows, pictures, colours and text. Read before any UI or look work.
tags: [vault, preferences, ui]
areas: [ui, vfx, animation]
---
# UI and look

- **Pictures first, for little kids:** every UI, reward and action works from pictures alone, with short clear text beside them (not no text). (2026-12-03, clarified 2026-12-09) Check: [text-only-for-kids](../recurring/text-only-for-kids.md)
- **No menu opens by itself;** no pop-ups over play; detail behind a tap. Only exception: the notification opt-in ask after the tutorial and 3+ minutes. (project instructions; 2026-12-08) Check: [menu-opens-by-itself](../recurring/menu-opens-by-itself.md)
- **HUD:** fewer buttons, related menus grouped, exactly one way into each screen, small dark clean icons, top row icons, Settings is a gear at the top right and last, no Plus perks button. (2026-12-09) Check: [hud-clutter](../recurring/hud-clutter.md)
- **Pick-one choices** (HUD size, songs) use dropdowns with text options, not rows of little picture boxes. (2026-12-09)
- **Menus** fill more of a phone screen so little scrolling is needed; no coin count in a menu's corner. (2026-12-09)
- **Colours:** never the pure purple window design again; white and pink theme. (2026-12-09)
- **Can't afford is a clear red,** never a pink: "the red when not being able to afford something looks more like a pink then red its not obvious". One red for every buy button the player cannot afford yet (`ShortLook`, switch `shortRed`, issue 3372). (2026-12-16)
- **No green on green:** "the green on green buttons for confirming things looks bad". A green picture (the tick) never sits on a green button; it gets a white badge (`SureButton`, switch `sureClean`, issue 3283). (2026-12-16)
- **Windows** close on a tap outside; menus use more of the phone screen; volume sliders default 50%. (2026-12-09)
- **Bells** are not in the money display: a small gentle side pop-up, total in the event shop. (2026-12-09)
- **Phones:** landscape lock, no cutscene black bars, nothing cut off at the smallest phone. (2026-12-08) Check: [phone-overlap-and-clipping](../recurring/phone-overlap-and-clipping.md)
- **Text:** no letter holes in outlined words. (2026-12-06) Check: [letter-holes-and-contrast](../recurring/letter-holes-and-contrast.md)
- **Look rule:** every UI or look issue names its look skills (`ui-review`, `roblox-gui`, `roblox-ui-genre-studs`, the Blender package for icons and portraits) and the thread uses them. (2026-12-09)
- **Copy what worked in Catch a Cat Cafe** (his own game): designs, UI, text outline, leaderboards. (2026-12-08)
- **Give up button:** a small Give up button in the bottom left of the screen while washing, for a player who wants to stop or is stuck; it sends the cat back to its owner in the waiting area. (2026-12-16, issue 3363, switch giveUp)
- **A locked thing says what opens it:** "hotel rooms build just says locked but its not obvious why". A locked row reads "Needs Cat Hotel" beside that build's picture, never a bare "Locked" (switch `lockWhy`, issue 3308). (2026-12-16)
- **Arrows are real arrows and point at the exact button,** and go once it is pressed or started: "using an actual arrow"; the goal arrow stops once the build is started; a ready build gets an arrow to Upgrades, then to its Finish button (switches `rowFinish`, `goStarted`, `readyArrow`, issues 3355, 3356). (2026-12-16)
- **Big obvious action buttons:** "make the build buttons bigger not just small in the right side of box (make sure its fine across all devices still)" (switch `bigBuild`, issue 3355). A prompt that only opens a window opens at a tap, no hold (issue 3346). (2026-12-16)
- Full HUD calls: project memory `hud-layout`.
