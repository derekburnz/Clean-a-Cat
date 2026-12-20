---
name: pass-open-smooth
description: CatPass first open still laggy after passOpenFast (issue 3520, passOpenSmooth): cause, fix, traps
---
- Derek 2026-12-17 6:54 PM ET: "cat pass a little laggy on first open" (after passOpenFast from issue 3376 had merged).
- Cause (from code, not measured in Studio): every CatPassWindow draw destroys and rebuilds all 30 level columns (about 900 instances), and a first open draws several times over several frames (on show, the layer's first size while the window grows, up to 3 fill passes). passOpenFast only joins draws asked in the same frame.
- PR 3543 merged 2026-12-17 8:10 PM ET. Not yet seen in Studio on dev.
- Fix, switch passOpenSmooth: a draw lays out every column's empty holder, fills the ones in view plus 2 each side at once, the rest 6 a frame after, nearest first; a newer draw (drawRound) stops older batches. Look unchanged once filled.
- Gate scene PassOpenSmooth compares each column's pieces with the switch off and on. Traps: in --devstate dev's switches are pinned on (h.flag(name,false) is ignored), passOpenFast defers the draw, so the scene advances 0.001 s to run the draw but no batch; dev state needed about 3 s (not 1 s) for all columns to fill because the window keeps redrawing while it settles.
