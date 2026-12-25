---
name: full-pass-ready
description: Live push in minutes (issue 4248, PR 4256): full check watch, pass by file hash, full-pass.sh
---
Times ET. PR 4256 MERGED 2026-12-24 12:51 AM (main a1762449), issue 4248 closed. The watch's first two real looks (1:00 and 1:11 AM) were green and rightly waited behind a full run another thread had started (51519720494). Its first own start was not yet seen when the thread closed: it was due when that run ended, about 2:10 AM. If `full-pass.sh` shows no pass and no run going, read the newest full-watch run's log.

- Before a live push: `bash games/clean-a-cat/tools/full-pass.sh` prints the newest main commit with a full check pass and the merges it leaves out. Publish that commit now; never start a full run when Derek says "send it to live".
- `full-watch.yml` (rules: `.github/scripts/full-watch.sh`) starts the full set by itself on main's newest green commit after every check run on main. One full run at a time; none while 3 checks wait for a machine; stops after 2 reds on the same files. Off: repo variable `ROLLING_FULL_CHECK=false`. It files no issue.
- A pass counts for a later commit that changes only documents: check.yml keeps `full-check-passed-inputs-<hash>` (hash of `tools/check-inputs.sh`), publish.yml takes it. A red full run leaves `full-check-failed-inputs-<hash>`.
- Measured 2026-12-24, first full run with PR 4342's shorter wait (51670200254 on 90546232, green): 57 min in all (4:29 to 5:26 PM), though 12 jobs first waited up to 19 min behind another full run. UI machines busy 18 to 54 min; slowest: small phone in dev's switch state, half 2 (54 min). Before it (2026-12-23): 42 to 91 min a machine, 92 to 101 min a run. More machines would starve pull requests (about 40 jobs at once): not done.
- NEW since PR 4342 (issue 4337, 2026-12-24): run 51670200254 on 90546232 was green in 57 min (the one before took 95), UI machines 18 to 54 min, about 14.5 machine hours instead of 27. One run measured. Repo pages (CLAUDE.md rule 17) still say about 90 minutes.
- Not done on purpose: a pass from only the scenes a change reaches (weakens the check).
- GitHub's cron comes 5 to 8 hours late on this repo (nightly at 3:17 AM ran near 11 AM; the hourly dev watch ran 12 times in 3 days). Chain new watches off `workflow_run`, not cron.
- Trap (issue 4329, 2026-12-24): GitHub can start the late nightly beside the rolling run; two full runs hold all 40 machines, so main's check and the dev publish wait and dev falls behind. Fixed in PR 4336 (merged 1:08 PM): both wait in one queue, `check-full`, in check.yml; a full run started by hand does not. Not yet seen working on GitHub: at the next nightly, look that one of the two shows as pending. A cancelled check on main with no jobs is normal (only waiting runs are dropped).
- Trap: `check-inputs.sh` reads the repo of the current folder, and a failed read still prints the empty hash e69de29: always check its exit code.
- Assumptions made while Derek slept: watch on by default, 2 reds stop line, 3 waiting runs line.
