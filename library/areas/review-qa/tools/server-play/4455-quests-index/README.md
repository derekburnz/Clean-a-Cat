# Quests, rewards and Index harness (issue 4455, 2026-12-25)

Needs the base from work/4426-core-systems/ (its README: shims.patch, mp.mjs, mplib.luau, DataService stub; live worktree at /home/user/mp, main at /home/user/dev).
Run: `./run.sh "mp|qf.luau|seed=2 min=50" "dev|qf.luau|seed=4 min=50"` (mp: live's commit and switches, dev: main and dev's). `ON=key` turns a switch on.

- qf: random play; quests, awards, Index stamps and coins compared with a second sum; every claim tapped four times. "indexpay" or "awardpay" of 5 to 25 coins is helper pay landing at the same moment, not a bug.
- gl: Main Quests from a place on: how=order, rejoin, late. Build timers are shortened in the save.
- c9: everything waiting at once: what Claim all pays beside what it says, and the permanent bonuses.
- wq: ten days of daily and weekly quests with a rejoin in the middle.
- ix: the real client's Index chance beside the server's, on and off Lucky Day.
- idx, wk: can every cat and pet be got; washes a dirt level 4 quest takes.
