
Closes #1705

## Why

Sync-Agent's Studio run on dev `cbd4d45`: with the box open and the kitten not picked up, the kitten later appeared in the tub, the wash meter came up, and "2 / 3 Pick him up" stayed up over the wash's step line.

Two minutes after the box opens with no pick up, the server puts the kitten in the tub by itself (`SudsRules.CARRY_SECONDS`). The client ends the opening scene then, but only the pick up itself ever took "Pick him up" off the tip line. A new player who opens the box and waits gets this.

## What

Switch `pickTipClear`, off by default (it goes on in dev by itself). Client only, `OpeningController` only, no remote or save change.

- The controller remembers that "Pick him up" is the tip showing (`pickTipShown`), the same way it already does for "Open the box".
- `clearScene` takes it off with the switch on. The pick up clears it as before.

## Test plan

- [x] strict types, unit tests, UI gate, `prepush.sh`
- [ ] On dev on a new save (Settings, Reset my game): open the box, then do not pick the kitten up. After two minutes he is in the tub and the tip line shows no "Pick him up"; the wash's own step line is readable.
- [ ] The usual path: open the box, pick him up ("Pick him up" goes), carry him ("Wash him" shows), set him down (it goes).

## Rollback

Turn `pickTipClear` off on dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

