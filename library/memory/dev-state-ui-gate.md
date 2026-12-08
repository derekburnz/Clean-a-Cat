---
name: dev-state-ui-gate
description: How to build the UI gate with every dev switch on at once, which CI does not do; found the 2026-12-01 phone UI issues 1459 to 1465
metadata:
  type: reference
  modified: 2026-12-01T16:54:30.292Z
---

CI's UI gate builds each scene with only that scene's own switches. Dev has about 263 switches on at once. To see what a player on dev sees (Model-Agent, issue 1446, 2026-12-01):

1. Run the flags workflow with target dev and action `show` (read only) and take the names that are ON from the job log.
2. In a scratch copy of `tools/cloudcheck/uigate-scenes.luau`, make `flag(name, on)` force `on = true` for those names, so a scene's `close()` cannot turn them off. Never commit that change.
3. Run `node uigate.mjs --profile <size> --flag <the names, comma separated> --out <folder>` for `phone`, `smallphone` (667 x 375, iPhone 7 and SE), `a06` and `ipadmini`. `--flag` alone is not enough, because `close()` resets switches between scenes.

Outputs, the contrast script (`contrast.py`, WCAG contrast of every text piece against what is painted behind it) and pictures are in the shared folder `Model-Agent/ui-pass-1446/`. Issue 1465 (Review-QA's) asks for this as a real gate mode; check whether it has landed before doing it by hand.

Known limit: the gate's dump has no legacy `TextStrokeTransparency` edge, so a button with only that 1 px edge reads worse in the script than on a device.
