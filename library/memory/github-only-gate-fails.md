---
name: github-only-gate-fails
description: UI gate scene red on GitHub but green locally: cause found 2026-12-18, how to reproduce
---
- 2026-12-18 (main 6c25c9d, run 50221441816, PR 3553): desktop InkCoverOn "2 plugs with the switch on, no cover" red on GitHub only, green in 4 local full runs.
- Cause: TextInk.applyAll walked the weak table `strokes` while apply added new plug outlines to it; Luau can skip keys when a table grows mid-walk. Whether it grows depends on when the gate's collector last ran (uigate.mjs collects only after the heap grows 256 MB), and the module tree passed into Luau carries absolute file paths, so the checkout path changes heap size and the result.
- Reproduce a GitHub-only gate fail: `git worktree add /home/runner/work/Clean-a-Cat/Clean-a-Cat <sha>`, copy node_modules into its tools/cloudcheck, run the same `node uigate.mjs --sizes "desktop,laptop"` as check.yml from there (about 45 min for desktop on a 4 core cloud box). It reproduced exactly.
- Rule: never add keys to a table while walking it with `for k in t`; copy the keys first. The gate's virtual clock (os.clock, tick, time) is deterministic, so timing is not the cause of such fails.
- GitHub artifact downloads are blocked from the cloud (blob host not on the allowlist).
