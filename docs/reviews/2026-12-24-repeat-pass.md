# Repeat pass, 2026-12-24 (issue 4245)

Derek, 2026-12-23 11:58 PM ET: "go through repeating issues having and save them to memory/instructions/issues where needed ... basically mini recursive improvement is what we are tryna implement (maybe make a skill for this and instruction/memory to repeat it), can also look for any other skills that are actually useful (not just adding bloat)".

How to run it again: skill `repeat-pass`. Due every 7 days (skill `routine-upkeep` section 5).

## What was read
- 47 Review-QA CHANGES NEEDED verdicts on pull requests since 2026-12-11.
- The Owner's words of 709 issues since 2026-12-11 (107 sound like a repeat).
- Derek's own messages in the coordinator chat from 2026-12-22 5 PM ET to 2026-12-24 (159 messages). The asks audit of 2026-12-22 (`2026-12-22-asks-audit.md`) covers his asks before that.
- Project memory `calls-latest`, the vault pages and their counts.

## Repeats found and where each was saved

| # | Repeat | Count | Who can stop it | Saved to |
|---|---|---|---|---|
| 1 | **The nightly vault run did not see most verdicts.** It looked for "Review-QA: CHANGES NEEDED"; since 2026-12-13 most verdicts open with "**CHANGES NEEDED** at". It also read ten pages of comments at most, less than a week on busy days. So reasons that came back were never counted. | 32 of 47 verdicts unseen | the net itself | Fixed here: `library/_tools/vault.py` reads every wording (selftest holds them) and enough pages. Seen lines of 11 pages brought up to date. |
| 2 | **A post to Derek that waits for a yes** when our own pick could settle it. "go with your recommendations", "yes for all", "dont wait on me". | 6 times in 30 hours | coordinator | Coordinator guide sections 3 and 6b, vault `talking-and-process`, project memory `repeats-for-coordinator`. |
| 3 | **"Are dev, live and Studio on the same version?"** and "send all to live". Live fell behind dev and nobody could say by how much without digging. | 6 asks and 5 asks in two days | a missing tool | Issue 4247 (one line with the three versions), issue 4248 (keep a full check pass ready so a live push takes minutes). Vault `tools-and-skills`. |
| 4 | **Not everything he reports becomes an issue.** "MAKE SURE EVERYTHING I SAY IS MADE INTO AN ISSUE", "remember to make issues for all issues i say". | 2 asks and the audit | coordinator | Coordinator guide 6b, vault `talking-and-process`, memory. |
| 5 | **One tap, two pop-ups,** or a price button that opens our card before the buy prompt. | 5 asks in three days (issues 3741, 4022, 4137, 4145, 4135 and 4139) | build threads | New vault page `pop-up-shown-twice`, check line (fail). |
| 6 | **A save mark an old server wipes:** a new once-ever key inside a table that a `clean` function rebuilds. | 2 PRs (3782, 4218) | build threads, partly a script | New vault page `save-mark-in-cleaned-table`, check line (fail), script idea in issue 4249. |
| 7 | **Fixed in one copy only.** The second back doorway took three asks until every plot model was walled ("it keeps repeating"); the tub build's finish faults, then "make sure the tub issues are not on other builds". | 2 subjects, 5 asks | build threads | `fix-did-not-hold` page and a new check line: the PR lists every copy it searched for. |
| 8 | **A fix that did not hold,** a new case since the audit: nothing loading after Skip (3285, 3997, 4178). | 20 subjects in all | build threads | Count on the page. The root cause part of an outside debugging skill: issue 4250. |
| 9 | **Loose files at the top of the library.** | 5 asks in all (2 new, 2026-12-22) | every thread | Count on the page. The 2026-12-22 clean up (issue 4073) and the tidy pass hold it for now. |

## Seen, already stopped by a tool (nothing added)
- A gate scene whose `close` left its switch on: 9 verdicts from 2026-12-15 to 2026-12-21, none since the gate puts switches back after every scene (issue 3822).
- A scene that passes at shipped sizes and fails at dev state sizes: 9 verdicts up to 2026-12-21, none since `prepush.sh --screens` runs every gated size (issue 3702).
- Threads that are done sitting idle: said again 2026-12-23, saved by its own thread.
- The same cats in every video: said three times on 2026-12-23, already on vault `game-and-store` with the video log.

## One-offs, dropped
- Two PRs each added a local function of the same name to one file and git merged them cleanly (PR 4155). One case; a cheap script idea all the same, in issue 4249.
- Store text that promised what the store does not do (PR 3453), an icon the image gate misread (PR 2937).

## Skills looked for (skill `find-skills`)
| Skill | Verdict |
|---|---|
| `systematic-debugging`, obra/superpowers, MIT, all three audits pass | **Take part:** the root cause phases and "three fixes failed, question the design", for repeat bugs only, name-only. Issue 4250. |
| `verification-before-completion`, obra/superpowers | **Skip, have it:** our checks already ask for a test that fails without the fix, and `rules.md` forbids "works" before the result is in. |
| `self-improvement`, pskoett/self-improving-agent | **Skip:** it keeps its own `.learnings/` log beside ours. The vault and project memory are that log; a second one would be the bloat. |

Looked for a skill for "retrospective or lessons learned": none worth taking beyond the above.

## For the next pass
- Did repeats 2, 3 and 4 stop? Count "go with your recommendations", "same version" and "make issues" in Derek's chat for the week.
- Did verdict counts on the vault pages move now that the nightly run sees them? Verdicts fell from about 40 in the week to 2026-12-21 to 3 in the three days after: check whether that is better work or reviews posted another way.
- Pages `pop-up-shown-twice` and `save-mark-in-cleaned-table`: any new case after 2026-12-24 means the line is not enough and a script is due.
