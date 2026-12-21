---
name: wall-flags
description: Spa side wall pennant strings removed (issue 3700, PR 3705): Derek's call, how
---
- Derek 2026-12-20 6:54 PM ET: the pastel diamond pennants on the spa side walls are "fine for the video but this does not fit a lot of cosmetic themes so remove them". Do not add base wall bunting back; looks that bring their own overhead bunting (CatPass, packs, overheadLooks) stay.
- They were plot.py `_Show_Tier2_Walls_Decor` (issue 2325), in all three spa plots. Removed from the generator and rebuilt with cloud bpy 5.2.4 (`build_all.py --only Area_SpaPlot`, about 3 min); no switch (decoration removal only).
- JSON compare against main showed only that Model gone plus Rojo_* ref ids renumbered: a safe way to prove a model rebuild changed nothing else.
