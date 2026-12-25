# Instruction files written for AI: research and plan

Date: 2026-12-25. Owner's words: "Put this in a format easiest for ai to follow not humans same with reorganizing md files to be optimized for ai reading/instructions not human can do research on this if needed", and "for ui notes etc make sure to maintain the obsidian vault and save the rest to other md files not main" (Derek, 2026-12-25 1:10 PM ET).

## What the sources say
| Finding | Source | What it means here |
|---|---|---|
| Under 200 lines per always-loaded file; longer files "consume more context and reduce adherence" | [Claude Code memory](https://code.claude.com/docs/en/memory) | `CLAUDE.md` has 81 lines but 13 KB: the count hides paragraphs of up to 1,715 characters. Count bytes, not lines |
| Headers and bullets are "easier for Claude to follow than dense paragraphs" | same | One rule per bullet. No bullet that holds five rules |
| When two instructions contradict, Claude "may pick one arbitrarily" | same | One home per rule, a link everywhere else |
| Every line takes attention on every task; keep what the code cannot show | [Claude Code best practices](https://code.claude.com/docs/en/best-practices) | Folder maps and rules for one kind of work leave `CLAUDE.md` |
| Capitals and IMPORTANT make current models over-apply a rule; a line that is still missed is lost in a long file or belongs in a hook | same | No added emphasis. A rule with no exceptions gets a script or hook |
| Say what to do rather than what not to do, and give the reason | [Prompting best practices](https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices) | Trigger, action, then a short reason where it changes a judgment call. Hard limits stay as "never" |
| XML tags help when instructions, context and examples are mixed in one prompt | same | Not needed here: our pages are instructions only, and Obsidian and GitHub show markdown |
| Models forget more rules as the count rises, mostly by leaving them out, and favour earlier ones. The best tested model held about 150 at once before a steep fall | [IFScale, 2025](https://arxiv.org/html/2507.11538v1) | Fewer rules in view per task, the costly ones first. The test used older models and keyword rules, so the number is a guide only |
| Context files did not clearly change success, and added up to 19 to 23% cost; agents do follow what they name; overviews did not help | [Evaluating AGENTS.md, 2026](https://arxiv.org/html/2602.11988) | Keep commands, conventions and corrections. Cut overviews |
| One study found an `AGENTS.md` cut median run time by 29% on small changes (quality not measured) | [arXiv 2601.20404](https://arxiv.org/html/2601.20404v2) | Mixed evidence: worth having, not worth making long |

## What we have (main, 2026-12-25)
- 245 KB across 32 pages: the always-read pages, area guides, traps and preferences.
- In the preference pages about a third of the text is quotes, dates and issue numbers (up to 44%).
- 35 KB is read by every thread before its area guide.

## Format for every instruction page
1. First line: who reads this and when.
2. Hard limits first, then the steps in order, then the rest.
3. One rule per bullet, at most 300 characters: when, then what to do, then `Why:` only if it helps judge a case the rule does not name.
4. Exact paths, commands and names in backticks. No "as above", no "see earlier".
5. One home per rule. Other pages link to it.
6. State what is true now. What it replaced, quotes and past cases go to a history page.
7. Plain words, whole sentences. No arrows, codes or dropped grammar to save space.
8. A table only to look something up, never to hold rules in long cells.

## Where things go
| Content | Home |
|---|---|
| Limits and commands every session needs | `CLAUDE.md` |
| Which area, what to read | `AGENTS.md` |
| How a thread works | `library/_shared/rules.md` |
| How one area works | that area's `CONTEXT.md` and `traps/` |
| Derek's preferences, UI notes included | the Obsidian vault, `library/vault/preferences/`: rule, date and issue number on one line |
| His exact words and past cases | new `library/vault/history/<page>.md`, linked from the page |

## No rule may be lost
1. Before the rewrite, list every rule on the old pages with a number.
2. Beside each: its new place, or the newer call that replaced it. An empty cell stops the pull request.
3. Every path, command, switch key, number and issue id on the old pages is searched for on the new ones by script. Each missing one is explained.
4. Review-QA reads the list against both versions.
5. Two test threads with no memory answer the same ten "what do you do when" questions from the new pages.

## Order
Nothing starts until pull requests 4553 and 4549 merge, since both change these pages.
1. `CLAUDE.md`, `AGENTS.md`, `library/_shared/rules.md`. Aim: 35 KB to about 20.
2. `library/coordinator/CONTEXT.md`, the area guides and traps.
3. The vault: preferences split from history, `checks.md` lines shortened.
