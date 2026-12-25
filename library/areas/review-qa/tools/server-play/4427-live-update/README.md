# Normal joins on the real save code (issue 4427)
Set up as in work/4456-outages, copy j1.luau to /home/user/mp.
- j1 "seed=1": 30 joins and rejoins, a save another server holds or takes over, leaving while it loads, 52 old saves
- j1 "chain step=x srv=<job id>" with a line `local PREV = <the SAVE line of the run before>` in front: one save carried between builds
