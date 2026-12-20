---
name: menus-and-windows
description: Derek's calls on windows, menus, cards, claims and reward screens. Read before any window or menu work.
tags: [vault, preferences, ui, menus]
areas: [ui, design]
---
# Menus and windows

## Size and place
- **A window fills a phone:** centred left to right and top to bottom, using most of the screen, never hanging low, little scrolling. (2026-12-09; said again 2026-12-15: "the menus are off centred and not using the entire screen still") Check: [menus-not-filling-phone](../recurring/menus-not-filling-phone.md)
- **Nothing cut off** at the sides, no control outside its box. (2026-12-16)
- **Nothing resizes, stretches or flashes while a window is open:** a tab switch or a toggle keeps the frame still and changes smoothly. (2026-12-16, said twice that morning; issues 3280 and 3322, switches windowSteady and tabFade)
- **Phone and PC layouts may differ.** Build the phone layout for the phone; do not shrink the PC one. (2026-12-16)
- **Every menu is checked on every device** (phones, tablet, PC, TV), and with a controller: B goes back, bumpers change tabs. (2026-12-15, 2026-12-16)
- Windows close on a tap outside or on the X; a popout too. (2026-12-09, 2026-12-16)
- A stand or booth opens its window when the player walks up to it. Nothing else opens by itself. (2026-12-16)

- **Window layout follows his reference pictures** (layout only, the white and pink stays): the title in the middle of a title bar with the window's picture on both sides, the body on its own panel, shop cards with a big picture, name and one line, crates as one row with the pack buttons side by side, quest rows with the count inside a thick bar and the reward in a framed chip. "update game menu ui designs (as in layout not theme) here are some clean designs" (2026-12-18, issue 3557, switches `menuFrame`, `shopCards`, `questRows`; pictures in the shared folder work/3557-menu-layouts/)

## Inside a window
- **Every piece says what it is.** A picture or number with no name is not enough: name the thing ("Daily gift", "Snow Crate"), give it one plain line, and put a verb or price on each button (Open, Take, Buy, Odds). A way into another menu is a titled card with a big Open button. "its not clear what epic / the crate even is ... not sure what +50 or the calendar buttons are for ... the gacha globe isnt even clear your supposed to click into that" (2026-12-19, issue 3587, switch `eventClear`) Check: [unclear-menu-pieces](../recurring/unclear-menu-pieces.md)
- **A window's own currency sits in its top right corner** (the event's bells in Winter Bells and the Snow Globe): "your current balance should be in corner top right". Dates and timers go small at the top left, never mid row: "ends date is not well placed either". (2026-12-19, issue 3587)
- **The lower part of a menu is as clear as the top:** pity, shard shop and results each get a titled card. "the bottom of the snow globe menu is poorly designed", "no need for the bottom part of the menu to be so unclear also for gacha" (2026-12-19, issue 3587)
- **Odds:** the odds button says "Odds" (the round % picture "looks a little weird"), and the odds page reads like a table: dark words on white cards, one per rarity, item left and chance right. "inside the odds menu is also not designed easy to read/see" (2026-12-19, issue 3587)
- **Claim buttons never take their own row:** the button sits on the card it claims. (2026-12-16)
- **The recap button is Claim!** for the reward card; it never walks off to grab the next cat by itself (the "our pick" faces may). (2026-12-16, issue 3333)
- **The step list stays short:** done steps fade out and the rest move up, so it never covers the scene. (2026-12-16, issue 3361)
- **Reward pictures fill their card,** big enough to sell the reward, never a small icon in a big box. (2026-12-16)
- **Claims go oldest first** (the oldest waiting door, day or gift opens first). (2026-12-16)
- **A locked row shows why** it is locked, with a picture. "Locked" alone is not enough: "Needs Cat Hotel" beside the hotel's picture (switch `lockWhy`, issue 3308). (2026-12-16)
- **Big obvious action buttons,** "not just small in the right side of box", fine on every device; a ready build is finished from its own row too (switches `bigBuild`, `rowFinish`, issue 3355). A prompt that only opens a window opens at a tap, no hold (issue 3346). (2026-12-16)
- **Arrows are real arrows on the exact button** and go once it is started: a ready build points to Upgrades, then to its Finish button (switches `goStarted`, `readyArrow`, issue 3356). (2026-12-16)
- Pick-one choices (HUD size, songs) are dropdowns with text options, not rows of little picture boxes. (2026-12-09)
- No coin count in a menu's corner, except where that window spends it (the Build, Supplies, Helpers, Hotel and Stall coins; the event bells, 2026-12-19). Volume sliders start at 50%. (2026-12-09)
- No pop-up over a full-screen menu except a warning or a purchase confirmation.

## Screens he has called
- **Rewards window:** Play gifts, Daily and Advent are tabs of one window with red "!" marks where a reward is ready (2026-12-17, issue 3529).
- **Daily rewards** sell coming back tomorrow: big pictures, Claim on today's card. No build skips as rewards ("kinda lame"). (2026-12-16)
- **Leave screen** sells coming back: most of the screen, on every device, the next reward in big text on one side and what the spa earns while away on the other. Honest numbers only (real reward, real rate). (2026-12-16)
- **Index:** a small rarity legend that jumps the list, and a cat details popout on tap. (2026-12-16)
- **What's new board:** readable without pressing Look; Look only adds detail. More text is fine here; an event shows small pictures. (2026-12-16)
- **Settings** is the gear, last in the top row. (2026-12-09)
- **Sale tags** show the real % off and keep the crossed out price. (2026-12-10)
- **On-screen buttons tied to a world thing** sit just below it and show only when the player is close; never left floating mid-screen. (2026-12-17, issue 3491)
