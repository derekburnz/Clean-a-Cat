# Every menu on every device, 2026-12-25

Issue 4353. Overnight check Derek asked for on 2026-12-24, done in the cloud with no Studio. Every window, tab, pop-up and HUD piece was drawn by the UI gate's fake Roblox with live 118's exact switches, the real uploaded pictures and the real fonts, then looked at by eye. Live was not touched.

## Summary

- 162 screens at 12 sizes. The gate had passed on the same build, so everything here is what it cannot see.
- Nothing found that stops a live player: every window has a way out and every purchase works. The one fault live players on an ordinary screen can see is the Christmas Pass on a laptop (4476): half of the Paid row is hidden until its switch is on in live. One button cannot be reached, only at the largest text: the Snow Globe's Odds button lies under the bells (each rarity's chance still shows beside it). Fixed on dev.
- The weakest place was Roblox's own largest text setting: about twenty lines ran over a button, a box or another line. All fixed on dev.

| Issue | Switch | What was wrong | Fix |
|---|---|---|---|
| 4366 | `shopTrue` | The Golden Sponge card said +20% and +200% at once, the dim behind a Shop info card stopped short of a phone's top edge, picture names touched the sentence under them | PR 4382 |
| 4372 | `menuTidy` | Eighteen small faults: counts and coins over words, a name cut, words off their row, "Start over?" over the window's X | PR 4419 |
| 4378 | `padPops` | On a controller the Shop's info card and the settings lists left the selection on the window behind them, and B closed the whole window | PR 4419 |
| 4383 | `bigTextHud` | At the largest text the like ask, Suds' bubble, the tutorial line and the quick buy's price ran into each other | PR 4419 |
| 4386 | `bigTextMenus` | At the largest text words were cut or ran over their button in Settings, Index, Crates, CatPass, Supplies, Winter Bells, Snow Globe, the town boards, What's new and the loading screen | PR 4419 |
| 4425 | `fillOnce` | On the first open of a session Profile stood up to twice too tall for a blink, and the CatPass grew 0.3 s after it opened (tablet and TV) | PR 4435 |
| 4431 | `padWordRoom` | On a controller the X key's letter covered the first letter of "Sure!" and "Show me", and the Music slider's keys were blank dots until their pictures loaded | PR 4435 |
| 4438 | `tinyPhone` | On the smallest phone a Daily card's line ran over its edges, "Uncommon" lost its last letter in the Index, a pet's Fuse button stood on its last line, a Settings line ended against its switch | PR 4444 |
| 4445 | `leaveFit`, `meterClear` | On the smallest phone the leave screen's banner ran past its pill ("Star Crate +2500, ready now!"), and at the largest text the wash bar's end lay over a six digit coin count | PR 4453 |
| 4459 | `lockCover` | On every device the dark cover on a locked Build row stopped short of both ends of the row, a pale strip at each end | PR 4468 |
| 4459 | `bigTextRows` | At the largest text: Settings words under their switch, "+15% tips" cut in the Bubble Crate, New! over a waiting cat's name, "LEGENDARY!" past its card, the Snow Globe's Odds button under the bells, the Christmas Pass level over its word | PR 4468 |
| 4476 | `passRoom` | On a laptop-sized window (1366 x 768, 1440 x 820, 1536 x 800, 1600 x 900) the Christmas Pass was taller than its room: the Paid row was cut in half with its Claim buttons, and the foot ran past the screen. On a tablet, a PC and a TV its outfits stood 25 to 35 px below the words Pets and Spa | PR 4478 |
| 4473 | `bigTextSpots` | At the largest text: the "Big Tips started!" banner over twice as wide as its words and over the coins, the "while away" pill over the coins (small phone), a sold out Snow Crate's chance under Odds (PC) | PR 4478 |

On live every fix stays off until its switch is turned on there; on dev it is on. Live stays on 118 until Derek's word. The go-live lines are in `docs/growth/go-live/`.

## What was looked at

| Part | Screens |
|---|---|
| HUD, wash steps, toasts, tips, recap, tutorial | 39 |
| Settings, Profile, Index, Who's next, Crates, Shop, Starter Pack, CatPass | 38 |
| Cat Hotel, Expeditions, Pets, Looks, Helpers, Rewards, Advent, free pet | 37 |
| Build, Supplies, Spa decor, Quests, Christmas Pass, Winter Bells, Snow Globe, Market, Town map, boards, What's new, leave cards, loading screen, reward pop-ups | 48 |

Sizes: phone 844 x 390, small phones 705 x 338 and 667 x 375, tablet 1180 x 820, PC 1366 x 768 and 1920 x 1080, TV 1920 x 1080 with a controller, and the largest text setting on the phone, the small phone, the tablet and the PC.

Also read or run: what the controller's selection and B do in every window, the words "Tap", "Click" and "Press" on each device, and closing and opening again each window that has a pop-up in it, and whether any window changes shape in its first half second (only Profile and the CatPass did).

The pictures were then measured by script on six sizes at normal text, and on four at the largest text and one more laptop size, 1440 x 820, with the newest dev code (those five with plain boxes for the pictures): every word against its box, words over words, words with something drawn over them, uneven gaps in rows and pieces off centre in their card. That found issues 4459 and 4473. The scripts are in the shared folder, `work/4353-menus-every-device/tools/`.

## Looked wrong and is not

- A blank square in the Starter Pack, round faces with nothing in them and an empty Profile tab picture: 3D views and player portraits, which the cloud cannot draw.
- An empty Helpers window in the scene `HelpersTabsTub`: the test opens a tub tab that moved to Build (issue 2349). Players have no way to open it.
- "Tap Index" on a PC: the test's own words, no part of the game says it there.

## Left alone

- 705 x 338 only: "Painted..." on the bar of two builds at once, and the like ask's X over the word "Starter" on the HUD.
- 705 x 338 only: the last row of a scrolling list is half cut at the foot (Shop codes, the Pets window's Fuse pill). It scrolls, and the cut row shows that.
- On a TV the tutorial's light round the Index button also takes in half of the "View Menu" hint under it.
- Quests on a TV changes its height by 3% in the first 0.1 s, inside its opening pop.
- 667 x 375 at the largest text only: with two pets on one helper a long helper name and "Next: +40%" end in "...".
- On phones at the largest text only: the like ask and its X cover part of the goal card until it is closed.
- 844 x 390 at the largest text only: in Who's next? the crown on an Epic cat's card touches the last letter of a long name ("Lilac Cloud").
- 705 x 338 at the largest text only: the word "Helpers" under its HUD button starts right at the screen's edge.
- 667 x 375 at the largest text only: "Common" in the Index's side list runs a few px past its pill.
- Tablet at the largest text only: the wide recap card shows one waiting cat to pick, not two, and none beside a six digit total. Who's next? still picks any of them. The rarity pills on the Catnip Bubble Bomb row touch the card's lower edge.
- PC at the largest text only: in the recap a "Legendary" plus "New!" row is a little wider than its picture, inside its card.
- What's new shows a thin strip of the next row at its foot: it says there is more to scroll.

## What could not be checked

- A real phone's own drawing of the fonts, about 15% wider at times. The fixes leave that room.
- How much Roblox really enlarges text at its largest setting: Roblox does not publish it. The check used 1.5 times.
- 3D views inside menus, player portraits, sound and how a window feels under a thumb. These need Derek's phone or Studio.

