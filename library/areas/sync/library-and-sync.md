# Library and sync

This repo (`derekburnz/Clean-a-Cat-Library`, public) holds the entry guide, the area contracts, past deliverables and a word for word copy of project memory. Why it exists: a Claude project's shared folder and memory can be lost and every thread starts fresh, so the library is what lets a new thread, or a whole new project, start where the last one stopped.

## Layout
`AGENTS.md` routes. `_shared/` holds the rules, `_templates/` the briefs, `areas/<area>/` each area's contract and files, `coordinator/` the coordinator guide, `memory/` the memory copy. The shared project folder mirrors it: `/mnt/project-files/<area>/` holds deliverables for `areas/<area>/`.

## Writing (any thread, in its own area)
1. Branch from the newest `origin/main` (the branch your session gives you).
2. Edit your own area folder. Update a file in place rather than adding a version beside it; never let a `.md` shrink without reading why.
3. Secret scan the change: `ghp_`, `gho_` or `github_pat_` followed by 30 or more characters, `sk-` followed by 20 or more, `AKIA` followed by 16, `BEGIN ... PRIVATE KEY`. Stop and tell the coordinator on a hit.
4. `python3 -I _tools/links.py` passes (every relative link resolves).
5. Commit, push, open a PR, read it, merge it (library PRs merge without asking). Never force-push: a forced snapshot once wiped hundreds of files from a library like this one.

## Sync routine (Sync-Agent)
1. Copy newer-wins from the shared folder `<area>/` into `areas/<area>/`, merging rather than overwriting a shorter copy.
2. Copy project memory and the project instructions into `memory/` word for word whenever they change (`project-instructions.md`, `project-memory.md` for `MEMORY.md`, one file per topic). Cut only what the public-repo rule keeps out, marked with an HTML comment.
3. Secret scan, links check, one commit, one PR, merge.

When to sync: when memory or the instructions change, before a lasting thread is replaced, at about 95% of the weekly usage limit, or when asked. No scheduled sync: each costs usage.

## Cleanup
Delete only what is superseded, in one commit that says what went and why; keep anything a status file or CONTEXT.md names. Git history keeps the rest. Every thread with the repo attached clones it: keep files under 95 MB, prefer compressed previews, keep rendered video drafts out.
