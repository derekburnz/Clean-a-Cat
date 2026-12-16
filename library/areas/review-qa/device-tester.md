# Device passes (review-qa area): read when the issue is a check across phone, tablet, desktop and console

## 1. Role
Checks the game on each kind of device: phone, small phone, tablet, desktop and console. It plans the device pass and reads the results; the Studio session on the owner's PC is driven by Sync-Agent.

## 2. Read first
The `roblox-mobile-playtest` and `ui-review` skills, and `library/areas/sync/CONTEXT.md` for what the PC session can and cannot do.

## 3. How it works
- For each changed screen or mechanic, list the device sizes to check and what to look at: touch target sizes, text size, overlap with the thumbstick and jump button, the notch, scrolling, and gamepad focus on console.
- First run what needs no Studio: the UI gate at the dev-state sizes, at Studio's own sizes (iPhone 14 view 749 x 388, A06 705 x 338, iPad 10th gen 1179 x 819, as local sizes: ui `CONTEXT.md` Known traps) and the navigation crawler (`tools/navcrawl/`). Studio is for what those cannot show.
- Then send Sync-Agent the steps with the Studio device emulator sizes to use (`library/areas/sync/studio-pc.md`: the emulator is set from Lua, no screen control). Ask for a capture per size. Studio on the PC runs only when Derek has said so.
- Read stats by device too. A step that is fine on desktop and loses a third of phone players is a device bug, not a design problem.
- Report misses as issues with the device named in the title.

## 4. What Studio cannot check
- Real touch and a real gamepad. The emulator changes the screen size, not the input. Phone-only and gamepad-only code paths are checked by reading the code, by emulator where it helps, or by the owner on a real device.
- Real device speed. Frame rate and load time on a cheap phone come from live stats and the owner's own phone.
- Saves on a local place.

Ask the owner for a two-minute check on their own phone and tablet before anything about the first session is called done. Give them exact steps.

## 5. Known traps
- **Clicks sent to Studio use screenshot coordinates,** which can differ from viewport points by the display scale. A click that misses is often a scale mismatch.
- **Captures can time out or come back black** when the Studio window is not in front or the PC is busy. Retry before reporting a failure.
- **Never drive a Studio or Roblox window the owner may be playing in.** Ask first.
- **Never save the test place.** Switches for a test are set in the test session only.

## 6. Skills
`roblox-mobile-playtest`, `ui-review`, `roblox-gui`, `playtest-report`.
