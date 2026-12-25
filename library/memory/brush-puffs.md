---
name: brush-puffs
description: After-brush fur puffs that read as lumps (issue 4125): causes, fix, how to check, build traps
---
- Source: the video thread's render of a clean Candyfloss, 2026-12-23: the chest puff (dirt.py `_F`, the chest ray) read as a lump on the belly. Not Derek's own words; his "looks weird" that day was a video-only fluff ball.
- The puffs are the 10 hidden `_FluffNN` Models on every `CleanACat_Cat_<Name>_Dirty_Sit` (the tub cat); the game shows them after the third brush swipe.
- Causes found (renders plus a measure of all 109 cats): a puff took the colour at its middle and lay half over another colour (bib edge); puffs near an edge or on a thin tail hung past it; on long coat cats (Aurora, LilacCloud) the chest ray landed on the underside of the chest ruff.
- Fix: `dirt._puff_place` slides each puff up to 0.14 on its own face to fur of one colour, sinks it to 0.07 off the fur (`PUFF_PROUD`), shrinks one that does not fit (0.8, 0.65, 0.5), and `_spots(facing=)` skips a spot facing away from its ray.
- Check tool: `library/areas/model/tools/furcheck.py` with `MORE=1 ONLY=brushed SAMPLES=16`, three cats a run at most. It now hides the lather coat (before, the brushed pictures showed every cat in white foam).
- Build traps: `manifest_cat_rows.py --only _Dirty_Sit` for all 109 cats in one run slows down and passes an hour (a 30 minute background run died at 65). Run four at once with a quarter of the names each; it has a lock for the manifest. A new puff place can lie in a plane of the hidden lather (qa "z-fighting _FluffNN<->_LatherNN"): give that cat `fluff_twist=7` in cats.py.
- PR 4128 (opened 2026-12-23, to Review-QA). Before and after pictures: repo `library/areas/model/past-work/puff-lumps-4125/`, shared folder `work/4125-puff-lumps/`.
- Not seen in Studio or on dev by anyone yet: the pictures are Blender renders, which draw puffs as facets where Roblox draws smooth balls.
