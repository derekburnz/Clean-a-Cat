---
name: merge-conflicts-hot-files
description: PRs conflict with main on shared files
tags: [vault, recurring, all]
areas: [gameplay, ui, animation, vfx, sound, tools, design, growth, model, store-art, qa]
match: ["conflict", "dirty with main", "out of date with main"]
---
# PRs conflict with main on shared files

**Area:** all

**Keeps happening:** Several threads edit the same hot files at once; the later PR goes red or sits dirty with no CI.

**Seen:** PRs 1783, 2091, 2442, 2556; about 19 change requests. Nightly: PRs 2281, 3020 (2026-12-13). Nightly: PRs 3114 (2026-12-15). Nightly: PRs 3395 (2026-12-17). Nightly: PRs 3740, 3782, 3786, 3796, 3983 (2026-12-24). Nightly: PRs 4278, 4330 (2026-12-24). Nightly: PRs 4609, 4637 (2026-12-27). Nightly: PRs 4770, 4784, 4836, 4864 (2026-12-28). Nightly: PRs 5076, 5110, 5120, 5148, 5152 (2026-12-30).

**Check:** Before review: `git fetch origin main && git merge origin/main`, then `git merge-tree --write-tree origin/main HEAD` is clean. Before touching a hot file, list open PRs that touch it (`gh api "repos/derekburnz/Clean-a-Cat/pulls?state=open&per_page=100"` then `pulls/<n>/files`). Append-only lists are one file per entry (issue 2246), decisions too (issue 4808, scripted: `tools/vault-checks.sh`).

**Who checks:** Author; Review-QA.

**Why it matters:** A red check emails Derek.

Back to [checks](../checks.md) · [vault home](../README.md)
