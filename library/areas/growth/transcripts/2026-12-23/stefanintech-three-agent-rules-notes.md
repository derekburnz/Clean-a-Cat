# "3 rules to steal" for agent code, from a Lauren Tan talk (Instagram reel)

- Creator: stefan_in_tech (posts about agent engineering), 155 s, talking to camera with slides
- URL: https://www.instagram.com/reel/DgKylXCoQKD/
- Read: 2026-12-23 in Derek's PC Chrome, view only (caption as page text, burned-in captions from eight frame grids at 1.2 s steps, so a few words between frames are missed). Issue 4235.
- Trust: opinion, second hand. He retells a talk by Lauren Tan (shown as React Compiler at Meta, then Netflix, now "Grok Bot at SpaceX"). The talk itself was not read. Every number below is SEEN on his slides only and not checked. He sells nothing; the reel ends with "save and follow".

## What it says
1. Hook: she "shipped 3,000 PRs last month", her whole team about 11,000 in a month, "about half a percent of them got reverted".
2. Rule 1, ban what agents misuse. Agents copy whatever is already in the codebase, so one hack turns into ten. Her example: the team banned one React call that agents kept getting wrong, with a lint rule, and it never shows up in review again.
3. Rule 2, review the proof, not the diff. In 2024 she reviewed 3 changes a morning, now about 300, and nobody reads 300 diffs. The agent runs the app itself, clicks through it and records videos, and the person looks at those. Most of her tokens now go into checking.
4. Rule 3, every correction becomes a check. When the agent messes up, do not add another line to the agents file: turn it into a lint rule, a type or a test, because a markdown line cannot enforce anything and agents even use it against you. Example: agents wrote comments explaining why their quick workaround was fine, the next agent read the comment and copied the workaround; a lint error on such comments took them from about 60,000 to about 1,200. In her words, at some point there is "nothing really left to review".
5. His own caveat: this is easier on a big company token budget.

## Verdict per claim
| Claim | Verdict |
|---|---|
| 3,000 PRs a month, 0.5% reverted | **Skip.** Not checkable, and a count of PRs proves nothing about our game |
| Agents copy what is in the code, so a hack spreads | **Half true, and we have the main guard.** True of our threads too. We guard with selene, luau-lsp, the Known traps in `CLAUDE.md` and Review-QA. What we lack is a ban list of our own: `games/clean-a-cat/selene.toml` has no custom rule, so a pattern Review-QA keeps sending back is still caught by a reader. Folded into issue 4236 |
| Review the proof, not the diff | **Have it.** The UI gate draws every gated screen at every size (`tools/cloudcheck/uigate.mjs`, `prepush.sh --screens`), bug fixes name a test that failed before (`library/vault/checks.md`, fix-did-not-hold), Studio playtests give screenshots and console output |
| Every correction becomes a check, not a markdown line | **Take, in part.** We started this in issue 3257: `games/clean-a-cat/tools/vault-checks.sh` and the Scripted marks in `library/vault/checks.md`. Counted today: 8 of the 36 fail or should lines are Scripted, 4 of those only in part. The other 28 still depend on a thread reading and remembering, and the vault rule for a reason seen twice is "new page and a checks line", which is the markdown habit the talk warns about. Issue 4236 goes through the 28 and changes that rule |
| Lint against comments that excuse a workaround | **Skip for now.** No case of this in our review verdicts that we can name. If Review-QA sees one twice it goes through the rule above |
| "Nothing left to review" | **Skip.** Our look work needs eyes: Derek's bug reports are mostly about how things look and feel, which no lint catches |

## What it means for Clean a Cat
- One thing taken: issue 4236 (tools). Script the part of each unscripted vault check that a script can catch, most seen first, and make "seen twice" mean a script line when a script can catch it.
- Nothing installed, nothing copied.
