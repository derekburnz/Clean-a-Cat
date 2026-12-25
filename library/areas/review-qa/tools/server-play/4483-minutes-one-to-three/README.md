# Playing the first minutes in the cloud (issue 4483)
The real server and client code run together, with pictures. In a throwaway copy of the repo (git worktree, node_modules linked): apply tools/shim.patch, copy DataService.stub.luau next to play.mjs, then
`ROOT=<copy> ON=<switches> OFF=<switches> LIMIT=600 FRAME=0.1 bash go.sh b <name> "follow=1 step=4.5 till=48" 60 > <name>.log`
b.luau plays by itself, g3 runs quickly to "Open the spa!", r proves cardAfterClaim. comp.sh <outdir> <words> makes the pictures (Blender), sheet.py a contact sheet. The scripts expect to sit in /tmp/w.
A switch is off only when the copy's dev-switch-hold.txt holds it. Traps: Claim taps do nothing in the copy (fire RequestGuideClaim instead), the counter cat's place is nan. A run boots in about 35 s.
