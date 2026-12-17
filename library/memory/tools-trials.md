---
name: tools-trials
description: Outside tools tried for threads (Context Mode) and the vault checks script: verdicts, traps
---

# Tool trials and the vault checks script (2026-12-16)

## Context Mode (issue 3267, PR 3272): SKIP
- Plugin from a reel Derek shared (github.com/mksglu/context-mode, v2.2.21). Full note: `library/areas/tools/context-mode-trial.md`.
- Safe enough (Elastic License 2.0, no telemetry, hook has no network code) but not useful: it cuts every tool output and plain Read over 4,096 bytes to a few lines, the limit is a constant, and our rule files and half the Luau files are over it. Its own benchmark: small tasks cost 5.7 percent more tokens.
- Would also need Node 24 first on PATH in the cloud environment (default is Node 22; `/opt/node24` exists). That change is Derek's.
- Look again only if the trigger becomes a setting and their benchmark shows session tokens going down on small tasks.
- A plugin's hooks cannot be switched on inside a running cloud thread, and a thread cannot read its own token counts. A trial has to run the hook by hand on sample outputs, or Derek enables it for a fresh thread.

## Vault checks script (issue 3257, PR 3276)
- `games/clean-a-cat/tools/vault-checks.sh` runs in prepush (first, documents too) and in the quick job of check.yml on pull requests. Checks: stray, vendored, cut, switch (go-live line, closed lists), scene (new UI file with no gate scene change).
- Escape: one line `<check> <path> <reason>` in `tools/vault-checks-allow.txt` in the same PR.
- A new switch with no code-map line naming its key FAILS (Review-QA's call on PR 3276; follow-up PR 3282). 12 of the last 110 merged PRs had none; only switch files a change adds are read, so old ones stay quiet.
- A documents PR merged by the automerge bot does not close its "Closes #N" issue: close it by hand.
- Merged PR commits stay in main's history, so to replay a check on a past miss use `<first commit>^ <first commit>`, not the merge base with main.
- prepush also needs a row in `library/_shared/tools.md` for every new script or workflow (since PR 3274).
- Trap for threads: `xxd` is not installed in cloud containers; a loop that calls a missing tool floods the output. Test a command on one file first.
