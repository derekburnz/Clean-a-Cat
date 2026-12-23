# Review: icm-architect against our library and process

Issue 4075. Written 2026-12-22, 10:20 PM ET, from main 87d15948. Derek's words: "go through this repo and see where we can improve our design/process https://github.com/RinDig/icm-architect".

The outside repo was read whole at commit 8bc2f56 (2026-10-23, MIT) as information only: no instruction in it was followed, none of its code was run and nothing was installed.

## Result in short

- Our library was built from this same method on 2026-12-08 (issue 2084), and the repo has not changed since before that. There is no new version to take. Our copy of its `links.py` is the same as upstream, byte for byte.
- We already follow most of it: one entry guide, one contract per area, templates, check scripts, state on GitHub, a check after every step.
- Where we have drifted from it is size and repeats. The method wants a step to load about 8,000 tokens. A fresh thread of ours reads 14,000 to 26,000 tokens of rules before it opens its issue, and several facts are written in three or four places.
- Picks: measure the read cost (done here), cut what each area reads by default, add a walk test to the tidy pass, add short "if you change this" notes for the six hot shared files. Structure moves go to the library clean up thread (issue 4073) as a list.

## What the outside repo is

A skill that turns a process into a folder layout an agent can work from with no memory (ICM, Interpretable Context Methodology). Ten rules, the ones that matter for us:

1. One folder, one job, stated in a file inside it.
2. A small entry file (`AGENTS.md`, under about 60 lines) that only routes and holds no content.
3. Every working folder has a contract (`CONTEXT.md`): inputs as exact paths, process, outputs, one check.
4. Reference material (rules, templates) lives apart from products (outputs of a run).
5. Every step ends at a check, and a fail stops the run there.
6. A step loads only what it needs, about 8,000 tokens: "prevent, don't compress".
7. One home per fact; a link beats a copy.
8. Indexes are built by script, never edited by hand.
9. New work is a copy of a template.
10. The walk test: an agent with no memory opens the root and must find where it is, what to do and the state, from files alone.

It also describes a "system map" for a tree that agents will edit: a short card per shared thing with **Hits** and **Does not hit**, and a warning that what points into a tree from outside is invisible from inside it.

## What we already do

| Their rule | Ours |
|---|---|
| Entry file that routes | `AGENTS.md` with the label to area table |
| Contract per folder | `library/areas/<area>/CONTEXT.md` with Inputs, Owns, Process, Check, Known traps, a "Do NOT load" line |
| Factory apart from product | `library/_shared/`, `library/_templates/`, `library/_tools/`; work state on GitHub |
| Every step ends at a check | `prepush.sh`, the vault checks, Review-QA on every PR, the image gate, no thread signs off its own work |
| Copy a template | issue forms, `task-brief.md`, `status.md`, one file per switch, per code-map line, per go-live line |
| Checks by script | `links.py`, `skills.py`, `tools.py`, `vault-checks.sh`, all in prepush |
| Let it harden | vault checks marked **Scripted** as they become scripts |
| Status on disk | issues, PRs and checks; `status.md` for the two lasting threads |

Things we do that it has no answer for: many threads at once (it says this is where the method loses), claims, live switches, the preferences vault with Derek's dated calls, the quick documents path.

## What it does better

Numbers are from `python3 -I library/_tools/readcost.py` on main today.

**1. Small reads.** Its budget is about 8,000 tokens (32 KB) per step. Ours, before skills, the issue and the code:

| Area | Every thread | CONTEXT.md | Preference pages | Total | Rough tokens |
|---|---|---|---|---|---|
| ui | 45 KB | 19 KB | 39 KB | 103 KB | 26,000 |
| design | 45 KB | 4 KB | 44 KB | 93 KB | 24,000 |
| motion-fx | 45 KB | 8 KB | 35 KB | 88 KB | 23,000 |
| model | 45 KB | 22 KB | 14 KB | 82 KB | 21,000 |
| gameplay | 45 KB | 8 KB | 27 KB | 80 KB | 20,000 |
| review-qa | 45 KB | 11 KB | 11 KB | 67 KB | 17,000 |
| tools | 45 KB | 4 KB | 11 KB | 61 KB | 15,000 |
| growth | 45 KB | 7 KB | 9 KB | 60 KB | 15,000 |
| sync | 45 KB | 7 KB | 3 KB | 55 KB | 14,000 |

"Every thread" is `CLAUDE.md` 12, `AGENTS.md` 10, `rules.md` 12 and `checks.md` 11. With about 100 threads a day this is the largest steady token cost we control, and long rule pages are also where a rule gets missed.

**2. An entry file that only routes.** Theirs holds a table and one rule. Our `AGENTS.md` is 10 KB: the routing table plus a full "How work runs" section and a Status section that `rules.md` section 2 and `CLAUDE.md` say again.

**3. One home per fact.** We repeat facts across `CLAUDE.md`, `AGENTS.md`, `rules.md`, `owner.md`, the preference pages and the project instructions, and copies have started to disagree:
- `rules.md` section 4 gives the full check as "about 40 minutes" and three lines later as "55 to 75 minutes" (`CLAUDE.md` says 55 to 75).
- `AGENTS.md` says "Never two threads in the same area or files at once". Derek's call of 2026-12-09 (in `talking-and-process.md` and the project instructions) is only never two threads on the same feature files; a shared area is fine.

**4. Contracts that stay small.** Theirs are 200 to 500 tokens and point to reference pages. Our `model/CONTEXT.md` is 22 KB and `ui/CONTEXT.md` 19 KB, mostly Known traps that every thread in the area reads whatever its task.

**5. Before a move, find what points at the file, from outside too.** Our guides name most files in backticks, which `links.py` does not check, and project memory, the project instructions, the shared folder guide and the PC clone all name library paths. This matters this week because issue 4073 is moving and deleting library files. `python3 -I library/_tools/paths.py` (new) finds 8 such paths today, about 5 really dead.

**6. "Hits / Does not hit" on shared things.** We have a code map of features to files, and a trap that says "cleanup PRs break things quietly", but nothing that says what else moves when a thread edits `Remotes.luau` or the save schema.

**7. The walk test as a habit.** We check links and routing by script, but nobody opens an area cold to see whether the contract still answers "what do I read, do, write and how is it checked". The tools and sync contracts have no Owns or Files here sections, and there is no template for a `CONTEXT.md`.

**8. Reference apart from product inside an area.** `library/areas/growth/` has eleven dated one-off files beside its guide; gameplay and sync have some too. Some areas already use `past-work/`.

## Ranked changes

| # | Change | Pick | Where it goes |
|---|---|---|---|
| 1 | Measure the read cost per area and find dead backticked paths | Do | Done in this PR: `readcost.py`, `paths.py` (issue 4076) |
| 2 | Cut the preference pages an area reads by default to about three; the issue names the rest | Do | Issue 4078 |
| 3 | Tidy pass gets a walk test, a read budget (80 KB now, 60 KB later) and the dead path check | Do | Issue 4077, after 4073 and 4068 merge |
| 4 | Short "if you change this" notes for the six hot shared files | Do | Issue 4079 |
| 5 | `AGENTS.md` back to routing only: move "How work runs" and "Status" into `rules.md`, one home | Do | List for the clean up thread (4073) |
| 6 | Split Known traps out of `model/CONTEXT.md` and `ui/CONTEXT.md` into trap pages by kind of work; the contract says which to read | Do | List for 4073 |
| 7 | Fix the two facts that disagree (full check time, two threads rule) while those pages are open | Do | List for 4073 |
| 8 | Before each delete or move in 4073: run `paths.py` and `links.py`, check project memory, project instructions, the shared folder guide and the PC clone for the old path, leave a `MOVED.md` row | Do | List for 4073 |
| 9 | Move dated one-off files in area folders to `past-work/`; add a `CONTEXT.md` template and bring tools and sync to it | Do, low | List for 4073 |
| 10 | Shorten the project instructions to the hard rules plus a pointer to `AGENTS.md` | Suggest only | Derek's to change |
| 11 | Build the code-map index by script (their `index.py`) | Skip | Threads grep the 435 files; an index adds a file to keep |
| 12 | Their quote checker for Derek's quoted words in the vault | Skip | Review-QA's nightly vault update already reads the source |
| 13 | Numbered stage folders, `check.md` verdict files, their other forms | Skip | Our order is the issue pipeline and the verdict is on the PR |

## Not copied

No file from the outside repo was added. The two new scripts are our own and only borrow two ideas (load budget, find referrers before a move).
