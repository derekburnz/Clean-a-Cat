---
name: repeat-pass
description: Use for the weekly repeat pass, or when Derek asks to go through repeating issues - find what keeps going wrong or what he keeps having to say, and put each repeat in the place that stops it (a script, a vault check, a rule, project memory, a new issue). Not for one bug or one preference (those go straight to their issue or vault page).
---

# Repeat pass: find what repeats, stop it where it starts

Derek, 2026-12-23: "go through repeating issues having and save them to memory/instructions/issues where needed (can search through all my chats ...) basically mini recursive improvement is what we are tryna implement (maybe make a skill for this and instruction/memory to repeat it)". First pass: issue 4245, write up `docs/reviews/2026-12-24-repeat-pass.md`.

The vault (`library/vault/`) already catches a repeat when a thread hears it. This pass catches what that misses: things said to the coordinator that never reached a thread, causes that only show across many PRs, and holes in the net itself. Each pass should leave less for the next one.

**When.** Every 7 days, as routine upkeep (skill `routine-upkeep` section 5: one thread, no new issue, PR titled "Repeat pass <date>"), and whenever Derek asks. One thread, about an hour. No subagents.

## 1. Gather (cheap first)

Window: since the date of the last write up in `docs/reviews/*-repeat-pass.md`.

1. **Review verdicts and his quoted words:** `python3 -I library/_tools/vault.py nightly --days <n>` (report only). Read three parts: Seen lines to extend, verdicts no page matches, owner's words not yet in the vault.
2. **Is the net whole?** Count the verdicts GitHub has: `gh api -X GET search/issues -f q='repo:derekburnz/Clean-a-Cat is:pr "CHANGES NEEDED" created:>=<date>' --jq .total_count`. If the nightly report found far fewer, the verdict wording or the page limit drifted: fix `library/_tools/vault.py` (its selftest holds every wording seen) before anything else. The first pass found 32 of 47 verdicts unseen for this reason.
3. **Repeat asks:** issues whose Owner's words say "still", "again", "keeps", "i said": `gh api -X GET search/issues -f q='repo:derekburnz/Clean-a-Cat is:issue created:>=<date> "still" in:body' -f per_page=100 --jq '.items[] | [.number,.title] | @tsv'` (then "again"). For each, find the earlier issue.
4. **His own chat** (what never became an issue: how we run, what he had to say twice to the coordinator). Read the coordinator chat for the window with the chat read tool, 100 a page. A cursor is `<unix microseconds>.<uuid>`: take the uuid from any real cursor and set the time to jump to a date. A page too big to show is saved to a file; run `python3 -I library/_tools/chatwords.py <file> ...` to keep only his lines (a day is 2 to 3 KB). Never paste a page into the thread. In the same pages check the coordinator's own posts to him: count those with a paragraph or a bullet over one sentence (`library/coordinator/CONTEXT.md` section 7, issue 4544); any at all is a repeat for the coordinator, with the count.
5. **Project memory:** `calls-latest` (his calls with times; two entries on one subject is a repeat) and any note whose description says "again" or "still".

## 2. Decide what is a repeat

A repeat is the same **cause** twice, not the same words: two verdicts for one reason, one ask made twice, one kind of bug in three places. Count it and keep the issue or PR numbers. Skip what a tool already stops (check the date of the last case against the date the tool merged), and one-offs.

Sort each repeat by who can stop it:

| Who causes it | Where the fix goes |
|---|---|
| A build thread, and a script can see it in the diff | A `tools` issue for `vault-checks.sh` or the gate. Never edit that script in this pass. |
| A build thread, only a person can judge it | A page in `library/vault/recurring/` (copy a short one), a line in `checks.md`, a row in the vault README. Needs `areas` and `match`. |
| Derek's taste, said again | The dated line on its `library/vault/preferences/` page gets "said again <date>"; said twice also gets a `checks.md` line. |
| The coordinator (it cannot read the repo) | Project memory: a line in the note `repeats-for-coordinator`, and if every wake needs it, one short line in the index. Copy the rule to `library/coordinator/CONTEXT.md`. |
| The way we work (a missing tool, a slow step) | One issue with the count and his words. |
| The net itself (matcher, nightly, this skill) | Fix it in this PR. |

One finding, one fix, in one place. If a rule already says it and it still repeats, another rule will not help: find why the rule is not read (wrong page for that area, the coordinator cannot see it, no script) and fix that.

## 3. Write it down

- `docs/reviews/<date>-repeat-pass.md`: a table (repeat, count, cases, where it was saved), what the last pass's fixes did (did each count stop?), what was skipped and why. Public repo: no money numbers, player names or private facts.
- Vault edits pass `python3 -I library/_tools/vault.py selftest`; pages stay under 4 KB.
- `--write` on the nightly command adds matched PR numbers to Seen lines; then `git checkout library/vault/inbox.md` (the inbox is Review-QA's).
- Follow-up issues from the Task form, each with the count and his words. No more than five a pass: pick the ones with the most cases.
- Project memory: update `repeat-pass` (date, counts, issue numbers) and `repeats-for-coordinator`.

## 4. Skills (only when a gap has a name)

For a repeat that a known method would stop and we have no guide for, run skill `find-skills`: a few searches, read the real `SKILL.md`, one tools issue per real find. A skill that repeats one of ours, keeps its own log beside the vault, or installs anything is a skip. "Looked, nothing worth taking" is a fine result; write it in the write up so the next pass does not search again.

## 5. Check the last pass

Before ending, for each fix of the pass before this one: did the count stop? A repeat that kept going after its fix gets a stronger fix (a script where a line failed), not a second line. A vault page with no new case for two weeks, or that a tool now enforces, is removed (vault README, Keeping it current).

## Report

One end report to the coordinator, bullets of one sentence or less: how many repeats found, where each went, the issues filed, and what only Derek or the coordinator can change (each with a pick).
