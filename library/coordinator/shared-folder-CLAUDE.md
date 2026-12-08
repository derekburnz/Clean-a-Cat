# Clean a Cat shared folder

Read this first. Keep it short.

## Layout
- `<area>/`: one folder per area, matching the library's `library/areas/<area>/`: `gameplay/`, `ui/`, `design/`, `tools/`, `model/`, `motion-fx/`, `growth/`, `review-qa/`, `sync/`, plus `coordinator/` for general files and references.
- Old role folders (`Gameplay-Engineer/` and the like) are moved into their area by Sync-Agent once the old threads end.
- Nothing else at the top level except this file.

## Where the truth lives
- Game code: repo derekburnz/Clean-a-Cat (its CLAUDE.md has the studio rules).
- Rules, area guides, memory copy: the same repo's `library/` folder (start at AGENTS.md in the repo root). The old Clean-a-Cat-Library repo was merged in on 2026-12-08.
- This folder holds deliverables and private files (money numbers, Derek's saved answers). Sync-Agent copies the public ones to the library.

## Rules
- Save a deliverable under your area's folder. Re-read a file a few seconds after writing it (network mount).
- No secrets, passwords or keys in any file.
- Do not leave old handoff or setup files.
