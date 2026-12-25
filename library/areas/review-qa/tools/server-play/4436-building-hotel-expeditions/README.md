# Building, hotel, expeditions and looks on the real server (issue 4436)
Set up as in work/4426-core-systems (worktree, npm ci, shims.patch and mp.mjs from this folder, patch made on main of 2026-12-25), one worktree at live's commit and one at main. Paths are fixed to /home/user/mp.
- bf.luau: building at random against its own model. "seed=1 n=220", also second (two builders)
- ex.luau: expeditions, wins against shown odds. "n=100 seed=1", also wins= key=
- lf.luau: looks bought, worn, swapped. "n=60 seed=1", also grow
- hx.luau: hotel rooms 3 and 4 and the crate wallpaper (both bugs)
- rx.luau: the roomsGone refund, 14 cases. cx.luau: crateWalls. sx.luau: old hotel stays, a tap mid wash, crates while building
- wc.luau: the real Build window with the real server. "client"
- xc.luau: the real Expeditions window with the real server: double taps on Send, Collect and Send again. "client". Held on dev, 2026-12-25
- pr.sh <root> <script> "<args>" ...: runs them side by side. DEV=1 is dev's state, ON= and OFF= list switches.
Traps: mplib's rich() pets "Snowpuff" and "Biscuit" are not real kinds (use "Blaze"). A build ending in the same tick as your ask is a race in the test, not a bug.
