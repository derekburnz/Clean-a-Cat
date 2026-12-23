# Clean a Cat shared folder

Read this first. Keep it short. Laid out by purpose on 2026-12-08 (issue 2102), tidied on 2026-12-10 (issue 2835), 2026-12-11 (issues 2908, 2910) and 2026-12-22 (issue 4073).

## Layout
Only this file and the folders below sit at the top level. Never put a loose file or a new area folder (`ui/`, `model/`, `review-qa/`) here: it goes in `work/`.

| Folder | What goes there |
|---|---|
| `work/<issue>-<name>/` | Everything made for one issue: pictures, renders, videos, sheets, scratch scripts (`work/1744-build-nudge/`). Long topics with no number: `work/store-art/`, `work/store-page-uploads/`, `work/group-brand/`. A folder whose issue closed over a week ago moves to `archive/` in the tidy pass. |
| `work/1798-page-video/` | The store page video. `current/` holds the files in use now (newest drafts, numbered reel, shot lists); `final/` the last approved cut; `drafts-*` and `takes-*` older rounds. A new round replaces what is in `current/` and deletes the round it supersedes. |
| `decisions/` | Derek's decisions page: `index.html` is the page source (publish it again to update the live artifact); `answers/` holds his saved answers, which stay private. |
| `references/` | Screenshots and videos of other games, one folder per game and date. |
| `inbox/` | Derek's screenshots and notes for the coordinator (`playtest-notes-<date>/`, `bug-pictures-<date>/`). The coordinator turns each into an issue. |
| `tools/` | Scripts that make pictures and videos: `gameplay/`, `model/`, `review-qa/`, `video/` (page video cut tools), `story-kit/`, `studio/`. |
| `notes/` | Guides not tied to one issue: `growth-playbooks/`, `specs-2026-12-08/`, and `upload-ids/`, every list of uploaded Roblox ids in one place (`upload-ids-<date>.txt`). |
| `archive/` | Old material nobody works from: studio reports, past pictures, parked and queued patches (`archive/motion-fx/`), and `work-closed-before-<date>/` (work folders of issues closed long ago). Deleting it for good is Derek's call. |
| `uploads/` | Derek's uploads. Leave alone. |

## Where the truth lives
- Game code: repo derekburnz/Clean-a-Cat (its CLAUDE.md has the studio rules).
- Rules, area guides, memory copy: `library/` in the same repo (start at its root `AGENTS.md`; the map of `library/` is `library/CLAUDE.md`). Videos and big pictures of the library are on the `library-media` release (`library/_shared/media.md`). Files from Derek's PC come in through `library/_tools/pc-inbox.sh` (PC `send`, cloud `get` into `work/<issue>-<name>/`).
- This folder holds deliverables and private files (money numbers, Derek's saved answers).

## Rules
- Save a deliverable in `work/<issue>-<name>/` for your issue. Make the folder if it is missing. Re-read a file a few seconds after writing it (network mount).
- Before ending a turn that wrote here, run `ls /mnt/project-files/` and move anything loose at the top into its `work/` folder. A path another thread gives you outside the folders above still goes under `work/`.
- A new version of a file replaces the old one under the same name; delete a draft once a newer round supersedes it. Never leave timestamped copies beside the plain name.
- Move files, never copy big ones. Never delete anything holding ids, Derek's answers or money numbers; move it to `notes/` or `archive/`.
- No secrets, passwords or keys in any file.
- Do not leave handoff or setup files; the issue and the library hold that.
