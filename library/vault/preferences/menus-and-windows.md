---
name: menus-and-windows
description: Derek's calls on windows, menus, cards, claims and reward screens. Read before any window or menu work.
tags: [vault, preferences, ui, menus]
areas: [ui]
match: ["window", "menu", "popup", "pop-up", "panel", "tabs", "close button", "scroll", "opens by itself"]
---
# Menus and windows

## Size and place
- **A window fills a phone:** centred left to right and top to bottom, using most of the screen, never hanging low, little scrolling. (2026-12-09; said again 2026-12-15: "the menus are off centred and not using the entire screen still") Check: [menus-not-filling-phone](../recurring/menus-not-filling-phone.md)
- **Nothing cut off** at the sides, no control outside its box. (2026-12-16)
- **Nothing resizes, stretches or flashes while a window is open:** a tab switch or a toggle keeps the frame still and changes smoothly. (2026-12-16, said twice that morning; issues 3280 and 3322, switches windowSteady and tabFade)
- **Menus stay as quick after an hour as at the start:** "lots of the menus seem to get more laggy overtime so look into that" (2026-12-16; issue 4031, leak check `leakcheck.mjs`, switch buildTick). A redraw leaves nothing behind, and a countdown changes its words, never the whole window.
- **A tab switch has no lag spike:** "little lag spikje when switching between these tabs" (Looks tabs), then "switching between looks/pets tab is slightly laggy". Redraw only what changes; reopening a window with nothing changed keeps its drawing. (2026-12-21; issue 3723, switch looksSwap)
- **A buy inside a window answers at the tap:** "minor lag when clicking levelup on a helper". Show the bought step at once, go back if the server says no, and draw again only the row that changed. (2026-12-22; issue 4012, switch `levelSnappy`)
- **Spa decor is its own tab of Upgrades, not part of the pets' Looks,** split by part ("lights/wallpaper/roof/counter"), with no line of worn looks and counts ("it just adds bloat and confusion"). Pieces of different parts, and cat accessories of different types, wear together. (2026-12-21; issues 3724, 3768, switch spaDecorTab)
- **A window never covers Roblox's own top bar buttons,** on any tab switch: "sometimes when swapping to looks tab it brings it too high overlapping buttons from roblox" (2026-12-21, PC; issue 3809, switch `underBar`).
- **Phone and PC layouts may differ.** Build the phone layout for the phone; do not shrink the PC one. (2026-12-16)
- **Every menu is checked on every device** (phones, tablet, PC, TV), and with a controller: B goes back, bumpers change tabs. (2026-12-15, 2026-12-16)
- Windows close on a tap outside or on the X; a popout too. (2026-12-09, 2026-12-16)
- A stand or booth opens its window when the player walks up to it. Nothing else opens by itself. (2026-12-16) **It closes again when the player walks off the ring:** "whats new menu popup should go away if walked away from the circle" (2026-12-19, issue 3569, switch `boardLeave`) Check: [station-ring-broken](../recurring/station-ring-broken.md)
- **A window is as tall as what it holds:** no big empty band under the cards or rows (the Daily tab of the Rewards window): "sometimes menus like the daily reward menu show a bunch of empty space and it looks weird". Filling a phone means the content fills it, not padding. (2026-12-19; Looks grid blank space 2026-12-17, issue 3516) Check: [window-empty-space](../recurring/window-empty-space.md)
- **List rows sit close together from the top,** a small even gap, never spread out to fill the window: "too much space between today's quests"; "put it closer together not so spaced"; "awards section of quest menu is a good example of what looks good" (2026-12-21, issue 3780, switch `questTight`). Fill a window with more rows or a shorter window, not wider gaps.
- **A window opens complete:** no pictures, icons or rows popping in after it shows. "crates menu when opened you can see everything load in quickly but its weird seeing it all load in" (2026-12-19, issue 3584; CatPass "a little laggy on first open" 2026-12-17, issue 3520; said again 2026-12-19 "battlepass is a little laggy and loads in slowly when opened", issue 3601, switch `passKeep`) Check: [window-loads-in-view](../recurring/window-loads-in-view.md) Said again 2026-12-22: "little bit of lag on winter bells first menu open" (issue 3897, switch `boothKeep`); "crates can still be seen loading in when menu opens" (issue 3874, switch `shelfWhole`).

- **Window layout follows his reference pictures** (layout only, the white and pink stays): the title in the middle of a title bar with the window's picture on both sides, the body on its own panel, shop cards with a big picture, name and one line, crates as one row with the pack buttons side by side, quest rows with the count inside a thick bar and the reward in a framed chip. "update game menu ui designs (as in layout not theme) here are some clean designs" (2026-12-18, issue 3557, switches `menuFrame`, `shopCards`, `questRows`; pictures in the shared folder work/3557-menu-layouts/)
- **A short list sits at the top**, under the tabs, not spread to the middle with blank space over it: "if not many ugprades left bring them to the top no need for so much blank space" (2026-12-21, Build window, issue 3764, switch `buildTop`)

- **Snow Globe window:** "Legendary pity" (not "sure"), no row of result tiles after a roll (the opening pop-up shows them), the shard shop right under the roll cards on their beige so it reads apart from the white pity bar. (2026-12-21, issue 3753, switch `globeTidy`) **A roll goes on the first tap, no confirm:** "dont give a confirm for roll in snowglobe gacha just do it" (2026-12-22, issue 3898, switch `rollNow`; Robux rolls keep Roblox's prompt).
- **Every tab at the top has a quick word** with its picture, never a picture alone: "can put quick text with these tabs inside upgrades menu" (2026-12-22, issue 3922, switch `tabWords`)
- **The Upgrades button and window are called Build** (house and hammer picture): "maybe change upgrade icon/menu to be "build" becaues it fits more of what it is now" (2026-12-22, issue 3939, switch `buildName`)
- **No section for one plain row:** "maybe add the decor section into buildings its too plain to have its own section" (2026-12-22, issue 3940, switch `decorInBuild`)
- **A build in progress is big and plain in the Build window,** never one small pill: its picture, the time left and a thick bar that fills, on the strip, on its own row and on the Spa Level card: "make the in progress builds more obvious" (2026-12-22, issue 4023, switch `buildNow`)

What goes inside a window (claims, buttons, rewards, odds, arrows): [window-parts](window-parts.md). Calls on single screens (Rewards, Daily, advent, shop, expeditions, stall, leave, Index, What's new, Settings): [menu-screens](menu-screens.md).
