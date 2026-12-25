# Washing, pets and crates on the real server (issue 4426)
Set up as in work/4407-playing-together (worktree, npm ci, shims.patch, mp.mjs from this folder). Paths are fixed to /home/user/mp.
- wf.luau: wash loop at random against its own sum. "seed=1 min=20", also nohelp, new, poor, coins=
- pf.luau: pets, crates and expeditions at random. "seed=1 n=400", also second (second slot pass)
- pb.luau: what each pet's row shows against what the server gives. "seed=1", also second
- c2.luau: real crate windows with the real server: one tap, a double tap, six in a row. "client seed=1 lag=0.2 gap=0.15"
- w2.luau: brush bought with a cat waiting, soap and clock after a Give up
- run.sh "<live|dev>|script|args" ...: runs them side by side. ON= and OFF= list switches, DEV=1 is dev's state.
