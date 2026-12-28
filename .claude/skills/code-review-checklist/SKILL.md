---
name: code-review-checklist
description: "Use when reviewing a game pull request or re-checking a new head before arming auto-merge: severity scale, Luau, switches, saves, purchases, models, UI, verdict format. Not for writing code. Deprecated APIs: the name-only skill roblox-code-review."
---

# Code review checklist

The one list Review-QA (and the `luau-reviewer` helper) works through on every pull request. The severity scale and parts of the Roblox checks are adapted in our words from EL4CTEO/roblox-skills `roblox-code-review` (MIT, `LICENSE-el4cteo`); the rest is our own rules from `CLAUDE.md`. Derek added it on 2026-12-05 (issue 1803, item 1).

Deeper lists this one points to, read only when the PR touches that area: `remote-security-checklist` (remotes, saves, text), `monetization-policy` (anything bought), `ui-review` (screens), `asset-pipeline` (models), `roblox-dev-skill/references/security-hardening.md` (exploit patterns, only for a new remote or a purchase). Do not run a second full security pass on top of this one.

## 1. Before reading code
- Note the exact head sha. Every verdict names it.
- `git diff --stat` against the merge base. A file outside the author's folders (`library/_shared/folders.md`) or a vendored file is a finding by itself.
- Open the preferences pages for the PR's area (`library/vault/README.md`, Preferences table). They are Derek's dated calls on UI, menus, the wash loop, the world, models, the store and tools. A change that goes against one is a should-fix at least, and CHANGES NEEDED when the page's line has a **fail** line in `library/vault/checks.md` or he has said it twice. Quote the line in the verdict.
- One feature per PR. The issue it is for is named ("Closes #N" only when no check is owed after the merge, else "Part of #N"), and nobody else has an open PR on it.
- A new head after a PASS: if the only change is main merged in, compare the added and removed lines of both heads against their merge bases. Equal means SAME_CODE; anything else is a fresh review.

## 2. Severity
- **Blocker:** the client decides a reward, currency, inventory or ownership; an unvalidated or unthrottled remote; a purchase granted outside `ProcessReceipt` or not idempotent by `PurchaseId`; a save path that can write defaults over a failed load or lose data; a secret or player data in the repo; unfiltered player text; paid random items without odds shown first or without the PolicyService gate; a first-session or tutorial change without an off switch; a script inside a model file.
- **Should-fix:** memory or connection leaks; per-frame remotes or per-frame instance creation; infinite yields; `InvokeClient`; client code that breaks when an instance has not streamed in yet; a menu that opens by itself; a deprecated API.
- **Nit:** naming, comments, magic numbers, dead code. Mention once; never hold a PR for a nit.

## 3. Luau checks
- **Server authority:** every remote validates types, ranges, ids against the catalog and ownership, checks distance and state on the server, and is rate limited. No yield between a check and a spend.
- **Saves:** session locking, `UpdateAsync` for read, modify and write, retries with backoff, `BindToClose` flush, player tables cleared on leave. Ask what a server still running older code does with the new save shape.
- **Lifecycle:** players and characters already present at start are handled; per-character state rebuilt on respawn; a player who joins after the state changed gets the whole current state, not only later updates; no top-level yields or require loops; one owner per piece of state.
- **Cleanup:** every `Connect` has a matching disconnect or dies with its instance; spawned parts, guis and attachments are destroyed; loops have an exit.
- **Phones:** no new per-frame searches or table churn on the client; effects and tweens run on the client (a server tween on a world part sends every step over the network); effects stay inside the counts in `docs/vfx/clean-a-cat/effects-list.md`.
- **Already there?** Grep `src/` for each new helper's name. A copy of one we have is a nit, or a should-fix when the copies can drift apart in what a player sees (issue 4720).
- **Style:** `--!strict`, `GetService`, `task.*` not `wait` or `spawn`, no `_G`. Gate passes (sourcemap, luau-lsp, Selene, StyLua) and CI is green on the head.
- **Bug fixes:** the PR names the test or gate scene that failed before the fix and passes with it. In doubt, take the change out and run that one test: if it still passes, it does not test the bug (should-fix). A bug that code cannot show needs a line saying how it was checked.
- **Proof** (issue 4538): the body's Proof lines are the author's word. Pick the one check, spec or scene the change leans on most and run it yourself at the head (one spec: `node run-tests.mjs --filter <Name>`; one scene: `node uigate.mjs --sizes phonedev --scene <Name>`), and name it in the verdict. Not run, not named: the verdict says so. A Proof line that claims more than its check covers is a should-fix.
- **Tests:** pure logic has a spec. A spec that only restates a constant is fine for a switch default, not as the only test of new logic.

## 4. Our project rules
- **Switch:** a new feature adds its key as its own file, `src/shared/LiveFlagSwitches/<key>.luau`, off by default, with its go-live file `docs/growth/go-live/<key>.md` (the lists inside `LiveFlags.luau` are closed; `merge-and-publish` section 3). Its off path leaves the old behaviour exactly as it was. A switch that must stay off on dev has a line in `tools/opencloud/dev-switch-hold.txt`.
- **Switch PRs may be armed together.** Only two that touch the same hot shared file go one at a time: the second merges main right before it is armed (`merge-and-publish` section 1).
- **Hot shared files** (`Remotes.luau`, toast and HUD modules): only the feature's own lines, unless the PR is a small one of its own.
- **Young audience:** odds always shown, no fake timers or pressure copy, players tap steps themselves, no menu opens by itself.
- **Models:** `library/areas/review-qa/tools/pr_qa.sh N` ends `pr_qa: PASS` (Blender QA and the grounded check, five model checks in all); no `Script`, `LocalScript` or `Source` in an added `.model.json`; uploads owned by the group (Creampuff Games); pivots and seats checked with the asset tools.
- **Public repo:** no player names, user ids, sales numbers or keys anywhere in the diff.

## 5. Verdict
Post one comment on the PR, ending with the Claude Code footer:

```
Review-QA: PASS | CHANGES NEEDED | SAME_CODE at head <sha7> (issue N, switch <key>).

Checked: <short list of what was read and why it is safe>
Findings: <severity, file:line, what goes wrong for a player, the fix> (none for a pass)

Restart: <none needed | needed, and why>
QoL: <what the player notices>
Sync test (dev, <switch> on): <steps the author runs in Studio and what to expect, including no console errors>
```

On PASS or SAME_CODE, arm auto-merge with a merge commit (`gh api -X PUT repos/derekburnz/Clean-a-Cat/pulls/N/ccr/auto_merge -f merge_method=MERGE`). If GitHub answers that the PR is already clean, merge it at the reviewed sha instead. Skip PRs labelled `on-hold`. Then tell the author, with the Sync test line: the author runs it.
