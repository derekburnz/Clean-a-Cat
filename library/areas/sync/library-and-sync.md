# Library and sync

The library is the `library/` folder of the game repo `derekburnz/Clean-a-Cat` (public), with the entry guide `AGENTS.md` at the repo root. It holds the area contracts, past deliverables and a word for word copy of project memory. Until 2026-12-08 it was its own repo, `derekburnz/Clean-a-Cat-Library` (issue 2084), now deleted. Why it exists: a Claude project's shared folder and memory can be lost and every thread starts fresh, so the library is what lets a new thread, or a whole new project, start where the last one stopped.

## Layout
`AGENTS.md` routes. `library/_shared/` holds the rules, `library/_templates/` the briefs, `library/areas/<area>/` each area's contract and files, `library/coordinator/` the coordinator guide, `library/memory/` the memory copy. The shared project folder holds deliverables by issue (`work/<issue>-<name>/`), laid out in `library/coordinator/shared-folder-CLAUDE.md`.

## Writing (any thread, in its own area)
1. Branch from the newest `origin/main` (the branch your session gives you).
2. Edit your own area folder. Update a file in place rather than adding a version beside it; never let a `.md` shrink without reading why.
3. Secret scan the change: `ghp_`, `gho_` or `github_pat_` followed by 30 or more characters, `sk-` followed by 20 or more, `AKIA` followed by 16, `BEGIN ... PRIVATE KEY`. Stop and tell the coordinator on a hit.
4. `python3 -I library/_tools/links.py . --skip docs games assets` passes (every relative link resolves).
5. Commit, run `bash games/clean-a-cat/tools/prepush.sh` (a documents-only branch passes in seconds), push, open a PR on `derekburnz/Clean-a-Cat`. A library PR is documents only: its checks pass in about a minute, its merge starts no dev publish, and any thread that did not write it may read it and arm auto-merge (no need to ask Derek). Never force-push: a forced snapshot once wiped hundreds of files from a library like this one.

## Sync routine (Sync-Agent)
1. Copy newer-wins from the shared folder `<area>/` into `library/areas/<area>/`, merging rather than overwriting a shorter copy.
2. Copy project memory and the project instructions into `library/memory/` word for word whenever they change (`project-instructions.md`, `project-memory.md` for `MEMORY.md`, one file per topic). Cut only what the public-repo rule keeps out, marked with an HTML comment.
3. Secret scan, links check, one commit, one PR on the game repo touching only `library/`; ask Review-QA (or any thread that did not write it) to read it and arm auto-merge.

When to sync: when memory or the instructions change, before a lasting thread is replaced, at about 95% of the weekly usage limit, or when asked. No scheduled sync: each costs usage.

## Cleanup
Delete only what is superseded, in one commit that says what went and why; keep anything a status file or CONTEXT.md names. Git history keeps the rest. Every thread and every CI run clones this repo, so it must stay small: pictures under 2 MB may go in `library/`; videos and anything bigger go in the shared folder, never in git (`.gitignore` refuses `library/**/*.mp4`). The old library's videos and big pictures are on the release `library-media` (`library/_shared/media.md`, `bash library/_tools/media.sh get <folder>`).
