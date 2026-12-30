---
name: public-repo-leaks
description: Private data reaches the public repo or Actions logs
tags: [vault, recurring, all]
areas: [gameplay, ui, animation, vfx, sound, tools, design, growth, model, store-art, qa]
match: ["secret", "player name", "user id", "userid", "sales number", "money figure", "budget figure", "actions log", "public log"]
---
# Private data reaches the public repo or Actions logs

**Area:** all

**Keeps happening:** Player notes printed in a public Actions log, ad budget figures in a plan, player names or ids in a script.

**Seen:** PRs 380, 432, 762, 769, 1810, 2039, 2067; memory `project-rules`. Nightly: PRs 4341, 4374 (2026-12-25). Nightly: PRs 4770 (2026-12-28). Nightly: PRs 5139, 5152 (2026-12-30).

**Check:** `git diff` and the PR body have no secret, user id, player name, player text, sales number or money figure. A workflow that reads player data prints it only when the repo is private. Money and account details stay in the cloud shared folder.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** CLAUDE.md rule 13; the repo is public.

Back to [checks](../checks.md) · [vault home](../README.md)
