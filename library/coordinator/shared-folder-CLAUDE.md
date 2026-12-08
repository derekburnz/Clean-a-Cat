# Clean a Cat shared folder

Read this first. Keep it short. Reorganized by purpose on 2026-12-08 (issue 2102). Nothing is deleted; old files are in `archive/`.

## Layout
- `work/<issue number>-<short name>/`: pictures, videos and renders for one issue (for example `work/1744-build-nudge/`). A few long-running topics have no number: `work/store-art/`, `work/store-page-uploads/`, `work/group-brand/`, `work/step-icons/`, `work/teaser/`. The store page video is `work/1798-page-video/` (`final/`, `drafts-*`, `takes-*`).
- `decisions/`: Derek's decisions page. `decisions/index.html` is the page source (publish it again to update the live artifact); `decisions/answers/` holds his saved answers, which stay private.
- `references/`: screenshots and videos of other games, one folder per game and date.
- `inbox/`: Derek's screenshots and notes for the coordinator (`playtest-notes-<date>/`). The coordinator turns each into an issue.
- `tools/`: scripts that make pictures and videos: `gameplay/`, `model/`, `review-qa/`, `video/` (page video cut tools), `story-kit/`, `studio/`.
- `notes/`: guides that are not tied to one issue: `growth-playbooks/`, `specs-2026-12-08/`.
- `archive/`: everything old, kept until after launch: old role files, sub agent folders, handoffs, dated notes, studio reports, upload id lists (`archive/review-qa/upload-ids-*.txt`), parked and queued patches (`archive/motion-fx/`). Old path `<Area>/x` is now `archive/<area>/x`.
- `uploads/`: Derek's uploads. Leave alone.
- Nothing else at the top level except this file.

## Where the truth lives
- Game code: repo derekburnz/Clean-a-Cat (its CLAUDE.md has the studio rules).
- Rules, area guides, memory copy: `library/` in the same repo (start at its root `AGENTS.md`). Videos and big pictures of the library are on the `library-media` release (`library/MEDIA.md`).
- This folder holds deliverables and private files (money numbers, Derek's saved answers).

## Rules
- Save a deliverable in `work/<issue>-<name>/` for your issue. Make the folder if it is missing. Re-read a file a few seconds after writing it (network mount).
- Move files, never copy big ones. Never delete; move old things to `archive/`.
- No secrets, passwords or keys in any file.
- Do not leave handoff or setup files; the issue and the library hold that.
