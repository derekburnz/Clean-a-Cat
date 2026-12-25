# Drawing every menu with real pictures

Made for issue 4353 (2026-12-25). The note with the traps is project memory `menu-eyes-pass`.

1. Make a git worktree of the live commit and apply `uigate-live-sizes.patch` (extra sizes `Lphone`, `Lipad`, `Lpc` and so on that use the live switches, and `PAD=file` for a controller). Refresh the live switch list in it first.
2. `one.sh <size> <part>` runs the scenes of `s<part>.txt` at that size into `/tmp/g/<size>-<part>`.
3. `r.sh <size>-<part>` turns them into pictures (`render.mjs`, `shots.js`), `sh.sh` puts them on a sheet (`sheet.py`), `zoom.js` enlarges a part of one.
4. Fonts come from npm: `@fontsource/fredoka-one` and `@fontsource/nunito`, unpacked in `/tmp/fonts`. `idmap.py` maps asset ids to the picture files in the repo.

## Three checks that measure instead of look (2026-12-25)
Run on the scene files of any gate run made with `--out dir`: `python3 word_overlap.py dir/scenes/*.json`.
- `word_overlap.py`: words wider than their box, and words drawn over other words (OVER and TT lines). A few px over at a TextRoom-fitted size is rounding, not a fault.
- `words_covered.py`: words with something solid drawn over them. Pop-ups over their window are meant to be there.
- `uneven_rows.py`: rows with uneven gaps and pieces not centred in their card.
