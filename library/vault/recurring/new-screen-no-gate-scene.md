---
name: new-screen-no-gate-scene
description: A new window, card or full screen ships with no UI gate scene
tags: [vault, recurring, ui]
areas: [ui]
match: ["gate scene", "uigate-scenes", "no scene"]
---
# A new window, card or full screen ships with no UI gate scene

**Area:** ui

**Keeps happening:** The gate only checks what a scene draws. New screens without a scene go unchecked at phone sizes, and long text (a "Save 346 (36%)" line) clips there.

**Seen:** PRs 2525 (Every Pass card), 2555 (PauseSummary), 2574 (warmTheme recolours every window), 2585 (TownGiftRoll), 2593 (rewardBurst). Earlier: PR 1683 rule that overlap fixes bring a scene. Nightly: PRs 2450 (2026-12-13). Nightly: PRs 3230, 3378, 3383, 3464 (2026-12-17). Nightly: PRs 3122, 3524, 3533, 3535, 3586, 3749, 3775, 3817, 3819, 3821, 3824, 3826 (2026-12-24). Nightly: PRs 4402, 4513 (2026-12-25). Nightly: PRs 4789, 4836 (2026-12-28). Nightly: PRs 5068, 5076 (2026-12-30).

**Check:** A PR that adds a window, card, full screen or a theme that recolours windows adds a scene file drawing it with its switch on (filled with real-looking data, the longest text), at desktop, tablet and a phone size, and turns the switch off in close.

**Scripted (issue 3257):** `games/clean-a-cat/tools/vault-checks.sh` fails a new file under `src/client/UI/` when the change adds or changes no scene file; a helper that draws nothing gets a line in `tools/vault-checks-allow.txt`. Shown failing on the first commits of PRs 2312, 2555, 2585 and 2593.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** Phone overlap is the most common bug class (see [phone-overlap-and-clipping](phone-overlap-and-clipping.md)).

Back to [checks](../checks.md) · [vault home](../README.md)
