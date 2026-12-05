Closes #1687

## Why

Sync-Agent's new-save run: standing at the spa door, the follow camera sat behind the Tools board. The board filled the view and hid the door cat and the counter for the 48 seconds Sync stood there, right when the game asks a new player to take that cat.

## What I found

The boards do not collide, so Roblox's camera never moves in front of them the way it does for a wall. Nothing in the game made a board give way to the view.

## What

Switch `boardFade` (off by default; goes on in dev by itself). Client only, no remote, nothing saved.

- `Shared/BoardFadeRules.luau` (pure, 8 tests): `crosses(from, to, half)` says whether a line crosses a box, in the box's own space; `next(level, inTheWay)` steps the see-through level by 0.25 toward 0.75 or back to 0.
- `Controllers/BoardFadeController.luau`: ten times a second it takes the props marked `WashHide` straight under Workspace (the Tools board and the builder board, the same mark the wash screen uses) and checks the line from the camera to the player's body against each board's box with 1 stud of padding. A board in the way goes to `LocalTransparencyModifier` 0.75 over three looks, and back when the view is clear.
- It leaves alone any part or decal that reads 1, so a shelf item `BoardProp.showDisplay` hid and a board the wash screen hid stay hidden. It writes at every look, so a part the wash screen puts back at an old level is corrected within a tenth of a second.
- A board's title screen is a SurfaceGui, which cannot fade, so it is turned off while its board is faded and turned back on only by this controller.

Cost: two boards, one bounding box and one read per part, ten times a second.

## Test plan

- [x] 8 unit tests, strict types, `prepush.sh`
- [ ] On dev or in Studio on a new save: stand at the door with the Tools board between the camera and you. The board turns see-through within half a second and the door cat shows through it. Turn the camera away: the board is solid again and its title is back.
- [ ] Buy a tool so a shelf item shows, fade and unfade the board: hidden shelf items stay hidden, shown ones stay shown.
- [ ] Start a wash with the board faded, then leave the wash: the board is solid or faded as the view needs, never stuck half see-through.

## Rollback

Turn `boardFade` off on dev.
