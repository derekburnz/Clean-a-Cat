---
name: floating-model-parts
description: Models with floating, loose, sinking or z-fighting parts
tags: [vault, recurring, model]
areas: [model, store-art]
match: ["floating", "floats", "z-fight", "sinking", "sinks", "loose part", "detached", "sticking through", "clipping through"]
---
# Models with floating, loose, sinking or z-fighting parts

**Area:** model

**Keeps happening:** Cats coming apart or sinking, bows floating off, shelves held by nothing, a floating hip bag.

**Seen:** Issues 1595, 1720, 1764, 1868, 2323, 2423; PRs 2378 (hip bag), 2581 (19 loose hotel parts). Nightly: PRs 2907 (2026-12-11). Nightly: PRs 2701 (2026-12-11). Nightly: PRs 3069 (2026-12-24). Nightly: PRs 4341 (2026-12-25).

**Check:** Run `GAME_REPO=$PWD bash library/areas/review-qa/tools/pr_qa.sh <N>` on every PR that adds or changes `assets/clean-a-cat/exports/*.fbx` or `rbx/*.model.json`; it must end `pr_qa: PASS`. Blender: `blender-asset-qa` gate before export.

**Who checks:** Author; Review-QA (fail, "Fails outright").

**Why it matters:** Derek: models must be top quality, no floating blocky cats (2026-12-08).

Back to [checks](../checks.md) · [vault home](../README.md)
