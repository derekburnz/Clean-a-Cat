# Controller run through, 2026-12-16 (issue 3259)

Derek, 2026-12-16: "controller run through and playtesting/emulating the washing minigames should be easily playable with button guides based on what device they are using / if console show console buttons, going back/closing menus, navigating ui, buying passes for robux, playing wash minigames should all be easy".

## How it was checked
- Code audit of every gamepad path on main ab23a9c (the files in issue 3259).
- Cloud UI gate at `console` (1920 x 1080), `phone`, `a06` and `smallphone` for the new gamepad scenes.
- Studio controller emulator run on the PC: see "Studio run" at the end.

## What a controller could do before this run

| Part | Result | Why |
|---|---|---|
| Walk-up prompts (take cat, put in tub, stands, crates) | pass | `PromptController` draws the pill with the gamepad button's letter; each prompt has its own `GamepadKeyCode` |
| Pick a tool at the side table | pass | the right trigger takes the glowing tool (`PickTool.press`) |
| Scrub the mud, foam, brush | FAIL | the gamepad's point is the middle of the screen (`ScrubController.pointerRay`) and the close-up holds the camera, so the point never travels over the cat; these steps count travel |
| Rinse, perfume | part | a held press sprays, but only at the middle of the screen |
| Claws | pass | the trigger snips the claw nearest the middle, one per press |
| Bow | FAIL | the bows stand at the side, not in the middle; a gamepad cannot drag |
| Photo | FAIL | the camera stands at the side, not in the middle |
| Recap, Next cat | pass with `gamepadNav` | Next cat is the first pick |
| Open a window from the HUD | hard | only Roblox's own select button reaches the HUD, and nothing on the screen says so |
| Close a window, go back | pass with `gamepadNav`, `windowBack` | B closes and goes back to the parent window; no picture says so |
| Move inside a window | pass with `gamepadNav` | first button picked, gold ring, selection kept in the window |
| Tabs of a window | slow | reached with the stick only |
| Buy a pass for Robux | pass with `gamepadSafeBuy` | the buy button is never the first pick; the stick reaches it, A presses, Roblox's own prompt confirms |
| Suds's bubble | pass with `bubblePad` | X presses, B closes, letters shown |
| Button guides | FAIL | the wash hints show a finger and say Tap or Drag on every device; windows show no B |

## Fixes built in this run (one PR, one off switch each)

| Issue | Switch | What a controller player gets |
|---|---|---|
| 3262 | `padWash` | a wash hand in the close-up: the left stick moves it, the right trigger or A holds the tool down, a press anywhere takes the photo, bows are picked with the hand on them; a guide shows the stick and trigger pictures |
| 3263 | `padWindow` | B's picture on every window's X; LB and RB pictures at the ends of the tab row, and the bumpers change tabs |
| 3264 | `padMenu` | a guide under the quick menu with the select button's picture and "Menu"; the button puts the gold ring on Shop, a second press lets go |

Button pictures come from Roblox (`UserInputService:GetImageForKeyCode`), so an Xbox pad shows its letters and a PlayStation pad its shapes (`UI/PadKey`); a dark disc with the letter shows until the picture loads.

Filed and left to its own thread: 3265 `deviceWords` (Tap reads Press on a controller and Click with a mouse).

## Not covered
- The cloud gate has no real gamepad and cannot load Roblox's button pictures: it checks the letters under them, the layout and the rules.
- A PlayStation pad's pictures were not seen on a device.
- The wash hand's speed (0.8 screen heights a second, `PadCursorRules.SPEED`) is a first value; it wants a real controller.

## Studio run
Studio's Controller Emulator on the PC, main ab23a9c (before PR 3277), a local scratch place, every switch on, 1920 x 1080. `VirtualInputManager` cannot fake a gamepad there; the emulator can. Nothing was saved or published.

| Part | Result | Notes |
|---|---|---|
| Walk, take the cat (pill "X Take"), put in the tub | pass | |
| Scrub | FAIL | the right trigger and right stick leave the bar at 0% |
| Foam | FAIL | 1% at most |
| Claws | pass | 8 trigger presses, 3.6 s |
| Brush | FAIL | stuck at 2% |
| Bow | FAIL | the trigger, A and X do nothing |
| Perfume | pass | trigger held 2 s |
| Photo | pass | |
| Recap | part | nothing selected until the select button; first pick is the X; Next cat is 3 presses; after it the selection jumps to the HUD (issue 3294) |
| Shop | FAIL | 1 press to a 99 Robux buy, 5 to the 5 Robux pass, price readable; pressing a tab leaves the selection on a deleted button (3294) |
| Build, Quests, Pets, Daily, Crate odds, Rename | pass | B goes back to the parent window |
| Cats, Helpers | FAIL | a rebuild kills the selection (3294) |
| CatPass, Claim | part | first pick is Close; 4 of 7 and 11 of 14 buttons reached (3294) |
| Settings | part | the D-pad does not move the sliders (3295); the dropdown works |
| Profile | part | B closes all, not back to Settings (3294) |
| Suds's bubble | pass | X and B letters on a gamepad only |
| Prompt pill by device | pass | gamepad "X Take", keyboard "E Take", touch "Take" |
| Drop button | FAIL | no gamepad letter (3295) |
| Wash hint | FAIL | the touch hand is shown to gamepad players (3295) |
| Side ad | FAIL | selectable, and A on it sends the coin pass purchase request with no window first (3293) |

Roblox's own gamepad cursor (`GamepadService:EnableGamepadCursor`) was tried as a fix for the wash: the stick moves it, but A arrives as ButtonA, never as a mouse press, so it scrubs nothing. The wash hand of PR 3277 (`padWash`) is the fix; it has not been through the emulator yet.

Follow-up issues: 3293 (side ad), 3294 (selection lost when a window redraws, recap, CatPass, Profile), 3295 (Drop letter, wash hint, sliders), 3265 (device words).
