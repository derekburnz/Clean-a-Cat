# Roblox outages on the real server and the real save code (issue 4456)
Test code only: the save store is a fake one in Node that can be made to fail. Never touches live.
Set up as in work/4426-core-systems (a worktree per commit in /home/user/<name>, npm ci in tools/cloudcheck, shims.patch and mp.mjs from this folder; the scripts in /home/user/mp). run.sh <worktree> <script> "<args>" <seconds>; DEV=1 is dev's switches, ON= and OFF= list switches.
REAL=1 (run.sh sets it) runs the real DataService and ProfileStore on reallib.luau: net.isDown = true or a function(store name), net.slow, net.jitter, net.put(id, save), net.stored(id), net.close() (shutdown).
- o1: saves down at a join, at a leave with a rejoin, at a shutdown
- s1: the real LiveFlagService. "flags=30" the switches' store fails that long, "saves=9999" the saves' store
- k1: leave and rejoin the same server under random outages. "seed=1 n=20"
- g1: washes, crates, builds, expeditions, leaving at any moment, random outages. "seed=1 n=12"
- b1: purchases under outages, receipts sent twice. "seed=1 min=30"
- p1: game pass asks failing. "down=45"
- f1: switches read late, by hand (s1 is better). n1: the real client with saves down (slow, add "client")
Traps: "BADSAVE ... ActiveSession: holes" is the harness (no PlaceId). Methods in the shim's OWNERS list cannot be replaced through UIShim.methods; UserOwnsGamePassAsync reads methods.ownsPass.
