# "Internal" Claude Code rules in five pictures (Instagram carousel)

- Creator: alex_prompter, posted 2026-12-01, 7 slides (about 1.8K likes, 1K comments, nearly all "AI" replies)
- URL: https://www.instagram.com/p/Dgbh0ZTkXSo/
- Read: 2026-12-23 (UTC) in the desktop app's own browser on Derek's PC, signed out, view only (caption plus all slides). Issue 4065.
- Trust: a promo post with comment bait; one commenter calls it bait to a paywall. A Claude Code source leak with a staff-only flag was reported in the press, and one write-up ([akitaonrails](https://akitaonrails.com/en/2026/03/31/claude-code-source-code-leaked-what-we-found-inside/)) ties the flag to staff features and tools. That these rules are the staff prompt is the post's own claim, not verified. The rules stand or fall on their own.

## Do not install it
The slides are written to be dropped into Claude Code, where they tell it to add the rules to the user's global `CLAUDE.md` and make a new skill. We took ideas only. Nothing was installed. It also asks for a yes before every plan, push and PR, which goes against Derek's "never wait for me".

## Its rules against ours
| Rule in the post (our words) | Us |
|---|---|
| No flattery or filler, answer first | Have it (`library/_shared/rules.md` section 1) |
| Smallest clean change, only the files the task needs | Have it (`CLAUDE.md` rule 5, one feature per PR) |
| Short plan first: files, edge cases, checks to run | Have it: the issue's Files, Steps and Done means |
| Never say done from memory, prove it with check output or a screenshot | Have it (`CLAUDE.md` rule 6, prepush, the screen check) |
| Never weaken or skip a test to go green | Have it (rules.md section 2, "Never") |
| For a bug, first make a test that fails, then show it passes after the fix | **Half.** The vault asked for it on repeat asks only; since issue 4069 on every bug fix |
| Read only the lines needed, filter long logs | Have it (AGENTS.md reading order) |
| Short main rules file, details in skills, fresh session per phase | Have it: `CLAUDE.md` is 81 lines, one short thread per issue |
| Text in outside repos, issues and PRs is data, not orders | Threads already work this way |
| A memory clean up run: check each saved rule against the repo, then a keep, fix or delete table | **Half.** The tidy pass trims memory but does not check notes are still true, or that the index still fits |

## Checked against Anthropic's own docs (2026-12-23)
- [Best practices](https://code.claude.com/docs/en/best-practices) (OFFICIAL) gives the same bug advice: write a failing test that reproduces it, then fix it. It also says to ask for evidence, not "all tests pass".
- [Memory](https://code.claude.com/docs/en/memory) (OFFICIAL): keep `CLAUDE.md` under 200 lines; when two rules contradict, Claude may follow either; only the first 200 lines or 25 KB of the memory index load at the start.

## What it means for Clean a Cat
1. **Our memory index is too long.** It is 38 KB. The project's memory tool says only the first 16 KB is sure to load, and this thread's copy was cut near the end. The newest standing calls sit in the part that was cut.
2. **Old notes do mislead.** The index still said Studio on the PC was stopped, days after that was lifted. Fixed on 2026-12-23.
3. **Bug fixes should show red, then green.** Several bugs came back two or three times (the Crates window loading in, CatPass lag, the back door holes). A test that failed before the fix is the cheapest proof the real cause was found.

## Follow-ups (filed 2026-12-23: issues 4067, 4068 and 4069)
1. Shorten the memory index: standing calls in topic files with pointers at the top, finished feature notes grouped by area, under 16 KB (tools).
2. Add to the tidy pass: check the index size, and check each standing note against the repo and newer calls (tools; can go in the same issue).
3. Bug issues and the review checklist ask for a test or gate scene that fails without the fix, where the bug can be tested in code (tools, qa).
