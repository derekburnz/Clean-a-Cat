---
name: controller-play
description: Controller run through (issue 3259, Derek 2026-12-16): padWash, padWindow, padMenu, PadKey, traps
---
- Derek 2026-12-16 8:06 AM ET: controller run through; wash minigames, back and close, UI navigation and buying passes must be easy on a gamepad; button guides must match the device (console buttons on console).
- Audit (code, main ab23a9c): in the close-up wash the camera is held and a gamepad's scrub point was the screen middle, so scrub, foam, brush, bow and photo could not be done. Windows had no B picture; the HUD was reached only with Roblox's select button with no guide.
- PR 3277 (one PR, three off switches): padWash (3262: Spa/PadCursor, PadCursorRules; left stick moves a wash hand, RT or A holds, any press takes the photo), padWindow (3263: B picture on the X, LB/RB step tabs, WindowTabs.step), padMenu (3264: UI/PadMenu guide under the quick menu, select button picks Shop). UI/PadKey draws Roblox's own button picture (GetImageForKeyCode) over a letter disc; use it for every new button guide.
- 3265 deviceWords (Tap reads Press or Click) was taken by another thread.
- Report: docs/playtests/2026-12-16-controller-run.md. Studio emulator findings go on issue 3259.
- Not yet seen on a real controller: A arriving unused in the close-up, the hand's speed (SPEED 0.8), PlayStation pictures.
- Follow-ups 3293 to 3295: PR 3457 (2026-12-16), switches padAdSafe (side ad A opens its window), padKeep (selection re-picked on redraw, recap Next cat, Profile back to Settings), padGuides (Y on Drop, finger hides under the wash hand, D-pad moves Settings sliders). Gate scenes uigate-scenes/PadKeep.luau. Still unseen in the emulator: CatPass and Claim reach, the Chances refusal, slider arrows.
- Traps: NextSelectionLeft = nil needs `:: any` for luau-lsp. StyLua may need two runs on a long `and not (...)` condition. luau-lsp (prepush) rejects require through a local folder variable; write require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("X")). The wash HUD's bottom row is named ToolTray, not ToolRow. `uigate.mjs --scene Name` needs the exact scene name. Gate pictures are screen px; AbsolutePosition is 58 px less on a phone.
