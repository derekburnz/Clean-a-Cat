---
name: review-scope-non-author
description: Which PRs any non-author thread may review (Derek option B 2026-12-03, issues 1533/1534); Review-QA keeps the rest
metadata:
  type: project
  modified: 2026-12-03T01:19:00.622Z
---

Derek chose option B on 2026-12-03 for the process ideas.

- Issue 1533: any thread that did not write a PR may review it if every changed file is docs (docs/**, README.md, .claude/skills/**/*.md) or switch-off only (adding names to dev-switch-hold.txt, or setting an existing key to true in OFF_BY_DEFAULT and nothing else). Review-QA keeps everything else: src, tests, tools, .github, assets (script scan and image gate), CLAUDE.md, .claude settings/hooks/agents, any price, odds or store lines even in docs, and any switch-on. A PR that mixes covered and uncovered files goes to Review-QA as a whole. Full wording is on issue 1533.
- Issue 1534: any thread may arm auto-merge on a PR that Review-QA passed. Live still needs Derek's own word.

**Why:** Derek wanted the review queue to move faster without loosening the checks on code, UI and money.
**How to apply:** route a PR by its files. Sync writes both into library/Working-Rules.md.
