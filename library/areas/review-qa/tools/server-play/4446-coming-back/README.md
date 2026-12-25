# Coming back the next day and later, on the real server (issue 4446)
Set up as in work/4426-core-systems (worktree, npm ci, shims.patch, mp.mjs), then run patch2.py (fake MemoryStore, GetSecret, RequestAsync) in each worktree. Live 118 also needs UIShim.setDate from main's ui-shim.luau.
Run: `NORAY=1 [ON=switch] timeout 110 node mp.mjs <script> "<args>" <most simulated seconds>`.
- r1.luau: 11 time zones, 154 visits: Daily gift, goals, play gifts. "seed=3"
- r3.luau: coins earned while away against the leave screen's rate, 55 cases, and a quick second join
- r4.luau: the come back tomorrow crate, 60 first and second joins (bug 4450, ON=returnOwnDay)
- r5.luau: builds, trips, Lucky Hour, pets after time away, 28 cases
- n1.luau: phone messages over 72 hours (bug 4447, ON=notifySure). Needs 30000 seconds
- a1.luau: the away coins line behind the loading screen, "client tap=2.5" (bug 4448, ON=awaySeen, FRAME=1)
- v5.luau: all words a returning player sees in the first 45 s, "client secs=45 skip=3"; v6.luau: the advent card after December 25, "client h=36"
Trap: the whole client on the real server stalls after about 5 s; start only the controllers you need (v5's list).
