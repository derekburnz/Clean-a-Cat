
Closes #1703

## Why

Sync-Agent's Studio run on dev `cbd4d45`: while the opening's "1/3 Open the box" tip is up, it covers a notice completely (the supply toast at 643,8 under the tip's pill at 605,6). With `toastTop` the notice bubble drops below the wash meter but knew nothing of the tutorial's tip line, which has the same spot at the top middle and draws over it.

## What

Switch `toastUnderTip`, off by default (it goes on in dev by itself). Client only, no remote or save change. A switch because the tip line is first session UI (rule 16).

- `UI/ToastCard`: with the switch on, while the tip line shows, its pill and the lip under the pill join the pieces the bubble drops below. The tip's holder has no size of its own and hides as a whole, so the holder's `Visible` decides and the pill gives the box.
- New gate scene `ToastTopTip`: the tip "1/3 Open the box" with a notice, at all sizes.

This is the only change to `ToastCard` in the pull request (a hot file).

## Test plan

- [x] UI gate (the new scene at desktop, laptop, phone and phone with comfort), strict types, `prepush.sh`
- [ ] On dev on a new save, or with the opening's tip up: cause a notice (buy a supply). The notice sits just below the "1/3 Open the box" pill and can be read in full.
- [ ] With no tip up, a notice sits where it did before.

## Rollback

Turn `toastUnderTip` off on dev.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

