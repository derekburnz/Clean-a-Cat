---
name: stray-or-cut-files
description: Scratch files, duplicated blocks or files cut off mid write land in a PR
tags: [vault, recurring, all]
areas: [gameplay, ui, animation, vfx, sound, tools, design, growth, model, store-art, qa]
match: ["tmp-", "scratch", "stray", "cut off mid", "pasted twice", "duplicate block", "vendored", "reformat"]
---
# Scratch files, duplicated blocks or files cut off mid write land in a PR

**Area:** all

**Keeps happening:** A tmp script left in tools, a function pasted twice, four files ending mid comment after a write stopped early, StyLua run from the root reformatting vendored files.

**Seen:** PRs 1825 (tmp-showme.mjs), 1848 (CounterHop.move twice), 1858 (four cut-off files), 56, 920, 973, 2281 (formatter).

**Check:** `git diff --stat` from the merge base: only files the issue names, no `tmp`/scratch names, no `src/server/Vendor/` change. Each changed Luau file still ends with its `return`. StyLua only from `games/clean-a-cat` with `--respect-ignores`.

**Scripted (issue 3257):** `games/clean-a-cat/tools/vault-checks.sh` fails a new scratch-named file, any `Vendor/` change, a code file with no newline at its end and a Luau file that ends in a comment. Shown failing on PR 1825's first commit and PR 1858.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** Cut-off shared files break every script that requires them.

Back to [checks](../checks.md) · [vault home](../README.md)
