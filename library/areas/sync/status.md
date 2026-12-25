# Sync-Agent status (2026-12-24, fresh Sync-Agent)

Read `CONTEXT.md` beside this file first. Work state lives on GitHub; this page holds only what a fresh Sync-Agent cannot see there. Older entries (2026-12-08 to 2026-12-20) are in git history.

## Now (checked 2026-12-24, 8 PM ET)
- **Focus is Derek's ads.** Live is frozen while they run: no live publish and no live switch change until his next word. No new game work is planned.
- **Live is version 118** on `90546232`, published 5:34 PM ET (publish run 51679011751). `CLAUDE.md` rule 17, `rules.md` section 5 and the `merge-and-publish` skill still say 117, the build before it.
- **Dev and the Studio copy are on `90546232` too.** The PC clone sits there, detached and clean, and Studio is closed. Move the clone only with a new `versions.sh --record-studio` note.
- **Main is one merge ahead** (`4452a70e`, PR 4344: ad pictures, Blender scripts and documents, nothing in the game build). Its dev publish failed once because the Rokit download answered 503, and was running again at the time of writing.
- **Switches:** dev and live matched at 5:38 PM ET but for `firstSure`, held off in live on purpose, and the three dev only ones (`starterAlways`, `ownerTest`, `figureWatch`).
- **Open issues: one.** 4338 (ad pictures) is claimed by the ads thread and stays open until Derek says the ads are good.
- **Open PRs: none.** Nothing is without an owner.

## Waiting
- **Memory copy** (`library/memory/`): last synced 2026-12-21. This thread runs on the PC and cannot read project memory, so the next sync needs a cloud thread, or the current text put in the shared folder first.
- **Studio queue:** empty.

## Standing calls from Derek
- 2026-12-20: "stop doing tasks inside sync". Studio takes, videos and other real work get their own task thread. Sync files issues, copies memory and does placement.
- 2026-12-17: always keep one Sync-Agent and one Review-QA thread open. This thread goes idle when out of work and never resolves itself.
