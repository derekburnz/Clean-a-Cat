---
name: full-check-missing
description: UI, effects or customer-motion PRs opened with only the quick prepush set
tags: [vault, recurring, ui, motion-fx]
areas: [ui, vfx, animation]
match: ["--full", "full pass", "full check", "full set"]
---
# UI, effects or customer-motion PRs opened with only the quick prepush set

**Area:** ui, motion-fx

**Keeps happening:** Since PR 2098 pull requests run only the quick set; the UI gate at all 12 sizes, the line checks (every effect running) and the map check run nightly. Threads keep opening UI and effects PRs without a `--full` pass, so Review-QA sends them back.

**Seen:** PRs 2281, 2447, 2450, 2456, 2476, 2479, 2498, 2499, 2518, 2519, 2554, 2582, 2586, 2588, 2593, 2596 (2026-12-09 alone).

**Check:** Any PR that touches `src/client/UI/`, `src/client/Effects/`, client audio, customer or owner motion, or adds a gate scene: merge newest main, run `bash games/clean-a-cat/tools/prepush.sh --full` on the head you push, and write "prepush --full passed at <sha>" in the PR body. Locally the phonedev size can run out of memory (2026-12-10); then run `check.yml` by hand with `commit=<sha>` and link the run.

**Who checks:** Author before the PR; Review-QA fails a UI or effects PR without it.

**Why it matters:** A red nightly full check emails Derek and blocks a live publish (it needs the full-check artifact on the exact sha).

Back to [checks](../checks.md) · [vault home](../README.md)
