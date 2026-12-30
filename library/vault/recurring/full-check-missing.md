---
name: full-check-missing
description: UI, effects or customer-motion PRs opened with only the quick prepush set
tags: [vault, recurring, ui, motion-fx]
areas: [ui, vfx, animation]
match: ["--full", "--screens", "full pass", "full check", "full set", "screen check"]
---
# UI, effects or customer-motion PRs opened with only the quick prepush set

**Area:** ui, motion-fx

**Keeps happening:** Since PR 2098 pull requests run only the quick set; the UI gate at all 12 sizes, the line checks (every effect running) and the map check run nightly. Threads keep opening UI and effects PRs without a `--full` pass, so Review-QA sends them back.

**Seen:** PRs 2281, 2447, 2450, 2456, 2476, 2479, 2498, 2499, 2518, 2519, 2554, 2582, 2586, 2588, 2593, 2596 (2026-12-09 alone). Nightly: PRs 3104, 3509, 3586, 3612, 3749, 3775, 3782, 3786, 3796, 3819, 3821, 3824, 3826, 3841 (2026-12-24). Nightly: PRs 4326, 4330 (2026-12-24). Nightly: PRs 4402, 4513 (2026-12-25). Nightly: PRs 4661 (2026-12-27). Nightly: PRs 4784, 4789, 4836, 4864 (2026-12-28). Nightly: PRs 5068, 5076, 5161, 5315 (2026-12-30).

**Check:** Any PR that touches `src/client/UI/`, `src/client/Effects/`, client audio, customer or owner motion, or adds a gate scene: merge newest main, run `bash games/clean-a-cat/tools/prepush.sh --screens` on the head you push (about 14 minutes; issues 3702, 4271), and put the line it prints after a pass, "prepush --screens passed, proof <code>", in the PR body, with any order notes it printed. The code belongs to that very change: client or shared code pushed later needs a new run and a new line (issue 4538; before it, 32 of 62 merged PRs named no commit and 4 had code pushed after their check). `--full` (55 to 75 minutes in the cloud, often hung) was the old ask; it stays for the nightly run and live, or when Review-QA asks for it on a wide change.

**Who checks:** Author before the PR; Review-QA fails a UI or effects PR without it.

**Why it matters:** A red nightly full check emails Derek and blocks a live publish (it needs the full-check artifact on the exact sha).

Back to [checks](../checks.md) · [vault home](../README.md)
