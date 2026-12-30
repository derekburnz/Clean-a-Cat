---
name: menus-and-windows
description: Derek's calls on windows, menus, cards, claims and reward screens. Read before any window or menu work.
tags: [vault, preferences, ui, menus]
areas: [ui]
match: ["window", "menu", "popup", "pop-up", "panel", "tabs", "close button", "scroll", "opens by itself"]
---
# Menus and windows

One call per line, with its date. His exact words: [history](../history/menus-and-windows.md). Open that only to settle what a line means.

## Size and place
- **A window fills a phone:** centred left to right and top to bottom, using most of the screen, never hanging low, little scrolling. (2026-12-09; said again 2026-12-15) Check: [menus-not-filling-phone](../recurring/menus-not-filling-phone.md)
- **Quests on a phone: one bar at the top and the lists get the rest.** The tabs stand in the title's place with the X at the end, and the window stands beside Roblox's buttons from the top of the screen, so it is centred in that room, not on the screen; where two columns do not fit there it stands under them. (2026-12-30, issue 5340, switch `questRoom`)
- **Nothing cut off** at the sides, no control outside its box. (2026-12-16)
- **Nothing resizes, stretches or flashes while a window is open:** a tab switch or a toggle keeps the frame still and changes smoothly. (2026-12-16, said twice that morning; issues 3280 and 3322, switches windowSteady and tabFade)
- **Menus stay as quick after an hour as at the start.** (2026-12-16; issue 4031, leak check `leakcheck.mjs`, switch buildTick). A redraw leaves nothing behind, and a countdown changes its words, never the whole window.
- **A tab switch has no lag spike.** Redraw only what changes; reopening a window with nothing changed keeps its drawing. (2026-12-21; issue 3723, switch looksSwap)
- **A buy inside a window answers at the tap.** Show the bought step at once, go back if the server says no, and draw again only the row that changed. (2026-12-22; issue 4012, switch `levelSnappy`)
- **Boxes in one list are all one size, and rows sit close.** (2026-12-23, Pets window, issue 4146, switches `petEven`, `slotsClose`)
- **Spa decor is its own tab of Upgrades, not part of the pets' Looks,** split by part ("lights/wallpaper/roof/counter"), with no line of worn looks and counts. Pieces of different parts, and cat accessories of different types, wear together. (2026-12-21; issues 3724, 3768, switch spaDecorTab)
- **A window never covers Roblox's own top bar buttons,** on any tab switch (2026-12-21, PC; issue 3809, switch `underBar`).
- **Phone and PC layouts may differ.** Build the phone layout for the phone; do not shrink the PC one. (2026-12-16)
- **Every menu is checked on every device** (phones, tablet, PC, TV), and with a controller: B goes back, bumpers change tabs. (2026-12-15, 2026-12-16)
- Windows close on a tap outside or on the X; a popout too. (2026-12-09, 2026-12-16)
- **A window opened from another goes back one step,** by a tap outside as by the X. (2026-12-23, issue 4140, switch `tapOutBack`)
- A stand or booth opens its window when the player walks up to it. Nothing else opens by itself. (2026-12-16)
- **It closes again when the player walks off the ring.** (2026-12-19, issue 3569, switch `boardLeave`) Check: [station-ring-broken](../recurring/station-ring-broken.md)
- **A window is as tall as what it holds:** no big empty band under the cards or rows (the Daily tab of the Rewards window). Filling a phone means the content fills it, not padding. (2026-12-19; Looks grid blank space 2026-12-17, issue 3516) Check: [window-empty-space](../recurring/window-empty-space.md)
- **List rows sit close together from the top,** a small even gap, never spread out to fill the window (2026-12-21, issue 3780, switch `questTight`). Fill a window with more rows or a shorter window, not wider gaps.
- **A window opens complete:** no pictures, icons or rows popping in after it shows. (2026-12-19, issue 3584; CatPass 2026-12-17, issue 3520, and 2026-12-19, issue 3601, switch `passKeep`) Check: [window-loads-in-view](../recurring/window-loads-in-view.md) Said again 2026-12-22 (Winter Bells, issue 3897, switch `boothKeep`; crates, issue 3874, switch `shelfWhole`).

- **Window layout follows his reference pictures** (layout only, the white and pink stays): the title in the middle of a title bar with the window's picture on both sides, the body on its own panel, shop cards with a big picture, name and one line, crates as one row with the pack buttons side by side, quest rows with the count inside a thick bar and the reward in a framed chip. (2026-12-18, issue 3557, switches `menuFrame`, `shopCards`, `questRows`; pictures in the shared folder work/3557-menu-layouts/)
- **A short list sits at the top**, under the tabs, not spread to the middle with blank space over it (2026-12-21, Build window, issue 3764, switch `buildTop`)

- **Snow Globe window:** "Legendary pity" (not "sure"), no row of result tiles after a roll (the opening pop-up shows them), the shard shop right under the roll cards on their beige so it reads apart from the white pity bar. (2026-12-21, issue 3753, switch `globeTidy`)
- **A roll goes on the first tap, no confirm.** (2026-12-22, issue 3898, switch `rollNow`; Robux rolls keep Roblox's prompt).
- **Nothing but the title stays pinned over a phone's list.** The odds, the bell amount and the end date stay the list's first row and scroll away. (2026-12-25, Snow Globe and Winter Bells, issue 4591, switch `topScrolls`)
- **Every tab at the top has a quick word** with its picture, never a picture alone (2026-12-22, issue 3922, switch `tabWords`)
- **Tabs down a window's side are one bar, never two columns,** on every device. All of them show at once on a phone, each a full 44 px tap; when there are truly too many the bar scrolls with half a tab and an arrow at its foot. (2026-12-25, Shop, issue 4493, switch `shopOneBar`)
- **The Upgrades button and window are called Build** (house and hammer picture), because it fits what it is now. (2026-12-22, issue 3939, switch `buildName`)
- **No section for one plain row.** (2026-12-22, issue 3940, switch `decorInBuild`)
- **A build in progress is big and plain in the Build window,** never one small pill: its picture, the time left and a thick bar that fills, on the strip, on its own row and on the Spa Level card (2026-12-22, issue 4023, switch `buildNow`)
- **One bar and one finish control per build:** only the strip at the Build window's top shows a build's progress bar and takes the finish tap, and the finish bar is as wide as the building bar; the build's own row keeps a small hammer or tick, no second bar and no Finish button (2026-12-23, issue 4141, switch `buildOne`; replaces the row's bar of `buildNow` and the row's Finish of `rowFinish`)
- **No build timer and no builders in any menu:** no bar, Finish button, bell, 2 builders button or word about waiting, and the rows start right under the tabs (2026-12-27, issue 4734, switch `buildInstant`; replaces the two lines above once it is on)
- **The Spa Level checklist stands at the Build window's left side,** not as a wide card over the tabs: the level, its count and each needed build with a tick, so the main area is only tabs and rows (2026-12-23, issue 4205, switch `spaSide`)

What goes inside a window (claims, buttons, rewards, odds, arrows): [window-parts](window-parts.md). Calls on single screens (Rewards, Daily, advent, shop, expeditions, stall, leave, Index, What's new, Settings): [menu-screens](menu-screens.md).
