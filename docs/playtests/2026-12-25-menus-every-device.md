# Every menu on every device, 2026-12-25

Issue 4353. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio. Every window, tab, pop-up and HUD piece was drawn by the UI gate's fake Roblox with live 118's exact switches, the real uploaded pictures and the real fonts, then looked at by eye. Live was not touched.

## Summary

- 162 screens at 11 sizes. The gate had passed on the same build, so everything here is what it cannot see.
- Nothing found that stops a live player: no window without a way out and no button that cannot be pressed.
- FOUND
- The weakest place was Roblox's own largest text setting: about twenty lines ran over a button, a box or another line. All fixed on dev.

| Issue | Switch | What was wrong | Fix |
|---|---|---|---|
| 4366 | `shopTrue` | The Golden Sponge card said +20% and +200% at once, the dim behind a Shop info card stopped short of a phone's top edge, picture names touched the sentence under them | PR 4382 |
| 4372 | `menuTidy` | Sixteen small faults: counts and coins over words, a name cut, words off their row, "Start over?" over the window's X | PR2 |
| 4378 | `padPops` | On a controller the Shop's info card and the settings lists left the selection on the window behind them, and B closed the whole window | PR2 |
| 4383 | `bigTextHud` | At the largest text the like ask, Suds' bubble, the tutorial line and the quick buy's price ran into each other | PR2 |
| 4386 | `bigTextMenus` | At the largest text words were cut or ran over their button in Settings, Index, Crates, CatPass, Supplies, Winter Bells, Snow Globe, the town boards, What's new and the loading screen | PR2 |

Every fix is off until its switch goes on, and live stays on 118 until Derek's word. The go-live lines are in `docs/growth/go-live/`.

## What was looked at

| Part | Screens |
|---|---|
| HUD, wash steps, toasts, tips, recap, tutorial | 39 |
| Settings, Profile, Index, Who's next, Crates, Shop, Starter Pack, CatPass | 38 |
| Cat Hotel, Expeditions, Pets, Looks, Helpers, Rewards, Advent, free pet | 37 |
| Build, Supplies, Spa decor, Quests, Christmas Pass, Winter Bells, Snow Globe, Market, Town map, boards, What's new, leave cards, loading screen, reward pop-ups | 48 |

Sizes: phone 844 x 390, small phones 705 x 338 and 667 x 375, tablet 1180 x 820, PC 1366 x 768 and 1920 x 1080, TV 1920 x 1080 with a controller, and the largest text setting on the phone, the small phone, the tablet and the PC.

Also read or run: what the controller's selection and B do in every window, the words "Tap", "Click" and "Press" on each device, and closing and opening again each window that has a pop-up in it.

## Looked wrong and is not

- A blank square in the Starter Pack, round faces with nothing in them and an empty Profile tab picture: 3D views and player portraits, which the cloud cannot draw.
- "Tap Index" on a PC: the test's own words, no part of the game says it there.

## Left alone

- 705 x 338 only: "Painted..." on the bar of two builds at once, and the like ask's X over the word "Starter" on the HUD.
- What's new shows a thin strip of the next row at its foot: it says there is more to scroll.

## What could not be checked

- A real phone's own drawing of the fonts, about 15% wider at times. The fixes leave that room.
- How much Roblox really enlarges text at its largest setting: Roblox does not publish it. The check used 1.5 times.
- 3D views inside menus, player portraits, sound and how a window feels under a thumb. These need Derek's phone or Studio.

