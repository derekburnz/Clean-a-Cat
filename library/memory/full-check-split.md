---
name: full-check-split
description: Full check UI gate split over 24 machines (issue 3865, PR 3866): parts, times, traps
---
- 2026-12-22: every UI gate size is built in fixed parts: 8 for dev-state sizes (2 machines, 4 parts each), 2 for the others (a machine each). `uigate.mjs --sizes <size> --parts 5-8`; `--names --plan` lists each part's scenes; check-sizes-test.sh proves each scene runs once per size.
- MERGED 2026-12-22. Green run 51020404018 on its head took 47 min in all, UI machines 19 to 46 (before: 80 to 90). Splitting only the non-dev sizes would not have helped: dev sizes were slowest with 4 parts already on one machine.
- Do not cut uigate-scenes.luau's own list (461 scenes) outside dev state: about 50 scenes leave a switch on for the later ones.
- GitHub ran 37 jobs at once on 2026-12-21, so there is no 20 job cap here.
- A new scene order shows order-only findings. WindowSteadyPopPets at a06dev is a lottery on main: it depends on the moment Pets opens (7 of 24 opens fail at 0.5 px slack, 3 of 24 at 1 px). ui issue 3868 is the real fix.
- Fast probe: a folder with one scene file and UIGATE_SCENE_DIR runs it alone; loop the open with different `h.UIShim.advance(k * 0.0071)` waits to tell timing from scene order. Bisecting dev scenes in a cloud thread is slow (20 to 35 s a scene): pick scenes that open the same tab group first.
