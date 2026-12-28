# Moved and deleted library paths

One row for each library file that moved or went, newest first, so an old path in project memory, an issue or the PC clone can still be found. Add a row in the PR that moves or deletes. A deleted file is in git history: `git log --diff-filter=D --name-only -- <path>` finds the commit, `git show <commit>^:<path>` reads it. The path map of the 2026-12-08 merge of the old library repo was `library/MOVED.md` (deleted 2026-12-22; read it with `git show 87d15948:library/MOVED.md`).

| Date | Old path | Now |
|---|---|---|
| 2026-12-28 | `library/areas/model/tools/`: 32 one-off scripts nothing named (`cust*.py`, `door_*.py`, `hotel_*.py`, `bowsearch.py`, `bowsearch3.py`, `bowsearch4.py`, `zf.py`, `zfcrate.py`, `zfwash.py` and others, most tied to a scratch folder that is gone) | deleted (issue 5012); flicker checks are `zfstrict.py` and `zfwhere.py` |
| 2026-12-28 | `library/areas/gameplay/past-work/roof-pictures-3924.png`, `library/areas/ui/past-work/leave-loud-4740.png` | deleted (issue 5012), nothing linked them |
| 2026-12-24 | `library/memory/derek-calls.md`, `how-we-work.md`, `queue-history-1.md` to `-3.md` | deleted, as in the project memory (issue 4073); his calls are in `library/memory/calls-latest.md` and the vault |
| 2026-12-22 | `library/README.md` | `library/CLAUDE.md` (the map of `library/`) |
| 2026-12-22 | `library/MEDIA.md` | `library/_shared/media.md` |
| 2026-12-22 | `CHOICES.md` (repo root) | `library/_shared/choices.md` |
| 2026-12-22 | `library/MOVED.md` | this page; the old map is in git history |
| 2026-12-22 | `AGENTS.md` sections "How work runs" and "Status" | `library/_shared/rules.md` sections 2, 3, 6 and 7 |
| 2026-12-22 | Known traps in `library/areas/model/CONTEXT.md` and `library/areas/ui/CONTEXT.md` | `library/areas/model/traps/`, `library/areas/ui/traps/` (a few stay in the guide) |
| 2026-12-22 | `library/areas/growth/<dated note>.md` (Instagram and video studies, events spec, monetization calls, recommended signals, countdown reel drafts) | `library/areas/growth/past-work/` |
| 2026-12-22 | `library/areas/sync/token-tools-review-2026-12-07.md` | `library/areas/sync/past-work/` |
| 2026-12-22 | `library/areas/model/store-art/` rounds before 2026-12-09, `step-icons/`, `image-gate-audit.md` and its sheets, both `group-brand-2026-11-30/` folders | deleted (issue 4073); the launch store set is `library/areas/growth/store-page-uploads/`, the step icons are `assets/clean-a-cat/ui/icons/hud/` |
| 2026-12-22 | unlinked pictures in `past-work/` (model, gameplay, ui), `library/areas/growth/teaser/`, `library/areas/growth/dev-purchase-test-checklist-2026-11-30.md`, `library/areas/motion-fx/parked/`, `library/areas/sync/studio-reports/` runs of 2026-12-07 and 12-09 | deleted (issue 4073) |
| 2026-12-22 | `library/areas/gameplay/portraits-2026-11-30-sha256.txt`, `library/areas/gameplay/uploads-2026-11-28/` | `library/areas/gameplay/upload-records/` |
