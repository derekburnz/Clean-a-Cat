# Padcrawl: drive every cloud gate scene with a pretend controller (issue 4412)

Never put this into the game's own files: it is a throwaway test harness.

1. `git worktree add --detach /home/user/pc origin/main`, then `git apply padcrawl.patch` in it (made on main 4e163bbf; the hunks in `ui-shim.luau` stand just before its last `return UIShim`, so later mains may need a hand).
2. `npm ci` in `games/clean-a-cat/tools/cloudcheck`.
3. Run scenes at TV size with live 118's switches:
   `PAD=/tmp/out.txt node uigate.mjs --profile consoledev --short-close --scene A,B --out /tmp/x`
   - `PAD_VIEW=1` presses the select button first (HUD scenes).
   - `PAD_TABS=1` steps LB and RB instead of crawling.
4. Read the file: START (what is ringed first), COVERED, DEAD, MOVED, UNREACHED and OUT are the suspects; B1 to B3 say what B did.

Traps: buttons called Sink with sel=false are blank tap catchers, not faults. A scene that draws a held still pose rings nothing. Cards scrolled off the top read UNREACHED. Four processes at most on the cloud box, about 8 scenes a minute in all.
