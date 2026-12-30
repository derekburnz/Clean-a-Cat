---
name: switch-rules-missed
description: Switch rules missed: no switch, no go-live line, a closed list edited, first-session change unswitched
tags: [vault, recurring, all code]
areas: [gameplay, ui, animation, vfx, sound]
match: ["no switch", "without a switch", "behind a switch", "switch file", "go-live", "closed list", "first session", "first-session", "tutorial", "code-map", "code map line"]
---
# Switch rules missed: no switch, no go-live line, a closed list edited, first-session change unswitched

**Area:** all code

**Keeps happening:** Rule 16: every new feature ships behind its own off switch file, with a go-live line and a code-map line; every first-session change too, even one line. Threads still miss one of the three, or edit the closed `LiveFlags.luau` lists, which also causes merge conflicts.

**Seen:** PRs 2121 (first-wash light, no switch), 2312 (closed list edited), 1783 (conflict in `LiveFlags.luau` KEYS), 1670; about 60 of 181 change requests mention a switch or go-live line. Nightly: PRs 2281, 2301, 2447 (2026-12-13). Nightly: PRs 3114 (2026-12-15). Nightly: PRs 3378, 3395, 3472 (2026-12-17). Nightly: PRs 3104, 3533, 3637, 3740, 3749, 3782, 3796, 3799, 3819, 3821, 3824, 3826, 3841 (2026-12-24). Nightly: PRs 4278 (2026-12-24). Nightly: PRs 4371 (2026-12-25). Nightly: PRs 4681, 4716 (2026-12-27). Nightly: PRs 4784, 4785, 4789 (2026-12-28). Nightly: PRs 5315 (2026-12-30).

**Check:** `git diff --name-only $(git merge-base origin/main HEAD)` shows a new `src/shared/LiveFlagSwitches/<key>.luau`, a new `docs/growth/go-live/<key>.md` and a new `library/_shared/code-map/<feature>.md`, and no change to the KEYS or OFF_BY_DEFAULT lists in `LiveFlags.luau`. Then run the go-live sweep in `library/areas/growth/CONTEXT.md`. Anything a player sees in the first session: switch, no exception.

**Scripted (issue 3257):** `games/clean-a-cat/tools/vault-checks.sh` fails a new switch file with no go-live line or no code-map line naming its key (12 of 110 merged PRs had no code-map line on 2026-12-16), and a key added to KEYS or OFF_BY_DEFAULT. Shown failing on PR 2312's first commit and PR 1858.

**Who checks:** Author; Review-QA (fail, "Fails outright" list).

**Why it matters:** A switch flips back in a minute; a bad first minute loses players.

Back to [checks](../checks.md) · [vault home](../README.md)
