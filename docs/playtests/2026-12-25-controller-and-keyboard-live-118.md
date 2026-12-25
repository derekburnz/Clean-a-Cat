# Controller and keyboard play on live 118, 2026-12-25 (issue 4412)

Can the whole game be played with only a controller, and with only a keyboard and mouse? Checked in the cloud on main 4e163bbf with every switch as live 118 has it, at TV size (1920 x 1080). No real controller was used.

**Answer: yes for keyboard and mouse. Yes for a controller too, with five gaps that never lose progress.** All five are fixed on dev, four of them behind off switches. Live is unchanged.

## How it was checked

- 162 gate scenes, every menu window and pop up among them, were driven by a pretend controller: what is ringed when it opens, whether the stick reaches every button, whether a ring is ever left behind another card, and what B does.
- The HUD scenes were driven again after pressing the select button, and LB and RB were pressed in 16 menu screens to step their tabs.
- The places that listen to a controller or key outside the menu windows were read in the code: prompts, wash, crate and gift rolls, build scenes, opening scene, loading screen, day banner.
- The Settings choices were followed from the card to what they change.

## Problems found and fixed on dev

| Issue | Switch | What a player saw |
|---|---|---|
| 4416 | `padRolls` | The crate roll says "Press to skip" but no button skipped it. A town gift's tick, chances and X could not be pressed; the card only left after 8 seconds. |
| 4417 | `padNames` | On a PlayStation controller the pills in the world and Suds's bubble showed Xbox letters: "X" for the square button, which reads as the cross. |
| 4418 | `padGiveUp` | In a wash nothing showed how to reach Give up. A photo taken with the right trigger had no flash or print. |
| 4421 | `padLetGo` | After the select button ringed a HUD button, B did not let go, so the stick would not walk. Y or Q dropped the carried cat behind an open menu. |
| 4422 | none, follows `gamepadSafeBuy` | The Roblox Plus card opened with its buy button ringed, so a child pressing A landed on the subscription prompt. |

## Checked and fine

- Every menu window rings a first button, reaches all its buttons and closes with B. With 4422 fixed, the first button is never a real money buy.
- After the select button every HUD button can be reached: the quick menu, the top pills, the goal card, the boost, the starter pack and Teleport Spa.
- LB and RB step the row of tabs above a window, both ways, and the ring lands in the new window: Settings and Profile, Pets and Looks, Build with Supplies and Decor. No other window has such a row. The tabs inside a window (Index, Quests, the Shop's list) are reached with the stick, not the bumpers, and show no bumper picture.
- Take, Drop, wash hand, tool table, claws, bow, photo, recap, build finish and loading Skip all answer a controller, and their guides match the button.
- Keyboard: E, F, G, R, T and Q prompts show the key they use, and only one prompt answers while a cat is carried. Words read Click on a PC and Press on a controller.
- Settings: Less screen shake and Less sparkle reach every effect with motion or particles, also ones already running (snow, petals, stands). The daily treats board is the one exception: its small bob keeps going until the board is next drawn. Hints, HUD size and the sliders do what they say.
- Colour alone: rarity has its word (the one exception is the crate's chance list on a crowded small screen, which shows a coloured dot beside the chance), switches say On or Off, ready things have a mark. A price you cannot afford is red instead of green or gold; to a red and green colour blind player it is still much darker, and a press says how many coins are missing.

## Known and left alone

- The All time and This week tabs on the town leaderboard take a click or a tap, not a controller. The board shows All time.
- The free pet sign takes a click; with a controller, walking into its ring opens the same card.

## Needs a real controller

- PlayStation pictures on the pills and in the bubble (`padNames`).
- A arriving in the wash close-up and in the gift pop up without a jump.
- X while Suds's bubble and a world pill both show X: the bubble should win.
- How the stick feels when it moves the wash hand, and whether the Index list scrolls back up to its first rows.

## Doing it again

The pretend controller is in the project's shared folder, `work/4412-controller-keyboard/`, with a how to. The gate itself can now press controller buttons (`UIShim.padPress`) and act as a PlayStation controller (`UIShim.setPad`).
