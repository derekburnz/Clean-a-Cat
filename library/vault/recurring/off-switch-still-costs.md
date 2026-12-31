---
name: off-switch-still-costs
description: New code runs work even while its switch is off
tags: [vault, recurring, ui, motion-fx]
areas: [ui, vfx, animation, sound, gameplay]
match: ["switch is off", "while off", "with the switch off", "while the switch is off"]
---
# New code runs work even while its switch is off

**Area:** ui, motion-fx

**Keeps happening:** A feature walks the whole PlayerGui and hooks signals on every label at start, then checks its switch. Off, it still costs every phone frame time, and errors in it are not behind the switch.

**Seen:** PR 2524 (textInk, gate 28% slower); pattern since used in WarmTheme (PR 2574). Nightly: PRs 3010 (2026-12-13). Nightly: PRs 3230, 3472 (2026-12-17). Nightly: PRs 3983 (2026-12-24). Nightly: PRs 4330, 4333 (2026-12-24). Nightly: PRs 4681, 4716 (2026-12-27). Nightly: PRs 4836 (2026-12-28). Nightly: PRs 5418 (2026-12-31).

**Check:** With the switch off, the new module starts no loops, hooks no signals and walks no trees; it starts the first time the switch turns on (listen to the switch attribute).

**Who checks:** Author; Review-QA (should).

**Why it matters:** Live phones pay for every off feature.

Back to [checks](../checks.md) · [vault home](../README.md)
