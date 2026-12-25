# Several fake players on the real server (issue 4407)
1. `git worktree add --detach /home/user/mp 90546232` (or another commit), `npm ci` in `games/clean-a-cat/tools/cloudcheck`.
2. `git apply shims.patch` in the worktree. Copy `mp.mjs` into `tools/cloudcheck`, the `.luau` files to `/home/user/mp` (paths are fixed in mp.mjs).
3. From `tools/cloudcheck`: `NORAY=1 timeout 100 node mp.mjs /home/user/mp/fuzz.luau "seed=1 min=5 n=6" 900`. Env `ON=` and `OFF=` list switches; the default is live 118's state.
Scripts: t1 two washers, t2 a plot handed over, fuzz random play and leaving, v1 to v3 the closed spa, r2 friend wash and one gift for three.
Ignore: "no event_next message id", ShadowTrimService. Not in the repo; one fake save store per player (`DataService.mp.luau`).
