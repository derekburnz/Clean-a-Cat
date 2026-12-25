# "The most respected AI engineers just sat down together" (Instagram reel)

- Creator: artofthepossible.ai, 114 s, talking to camera with slides. It ends on "comment eng" for links, which we do not do.
- URL: https://www.instagram.com/reel/DeOWWyHCofX/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption, burned-in captions every 0.4 s and the slides. Issue 4538.
- Trust: second hand. He retells an hour's talk between Matt Pocock and Lauren Tan, which was not watched. For the verification part two pages were read through a web fetch summary, not word for word: the page of Tan's own talk (https://ai.engineer/talks/O_zcc6Xl12g-all-code-is-slop-except-mine) and a write-up of her skill pack (https://developer.tenten.co/pstack-verification-agent-merge). Star counts and "200 times more productive" prove nothing for us.

## Verdict per claim
| Claim (our words) | Verdict | Us |
|---|---|---|
| Verification matters most: give the agent a place to run its own work, or you end up testing by hand and pasting errors back | Have it | `prepush.sh`, the UI gate, the play, join, ring, leak, scene and finish checks (`library/_shared/tools.md`) |
| Give it a browser tool (Playwright) | Skip | It drives web pages. Our screens are drawn by the UI gate, which presses buttons the same way (`UIShim.fire`), and `library/areas/review-qa/tools/navcrawl/` taps every button |
| A standing rule: test every stage by clicking through as a user would | Half true | The checks do it; no rule said the author has to name the player's way in. **Take:** the Proof lines in the pull request body (`library/_shared/rules.md` section 2) |
| Proof before "it works": a screenshot that the thing was checked | **Take** | See below |
| From the write-up: a verdict counts only for the exact patch that merges, and any later push that changes the patch needs a new one | **Take** | See below |
| From the write-up: the author's own word does not count, someone else runs the proof | Half true | Review-QA reviews every pull request and CI is the judge, but nothing asked Review-QA to run the author's proof again. **Take:** one line in `code-review-checklist` |
| From the write-up: up to ten checking agents on each change | Skip | Usage. One reviewer and the scripts |
| Block time once a week to improve the setup | Have it | Skill `repeat-pass`, weekly since issue 4245 |
| Let an agent read past chats, find what slows you down and propose fixes | Have it | `repeat-pass` steps, `library/_tools/chatwords.py` |

## The gap it showed
Our pull request check only looked for the text `--screens` in the body. Read on 2026-12-25, over the last 62 merged UI or effects pull requests whose history was at hand:
- 32 named no commit at all, only "passed".
- 4 had game code pushed after the check they named (4218, 4227, 4278, 4496).
- 4322 said the check "did NOT finish". It passed, because the words were there. (Its author was honest about it; the script was not reading.)

Now `prepush.sh --screens` prints a code worked out from the change itself, after a pass and never otherwise. The body carries it. The pull request check works it out again: no code, or a code of another version, is red with the fix named. Main merged in, comments and server-only changes keep the code, so nobody runs 14 minutes again for nothing.

What it does not prove: a thread could still print the code by hand without a run (`vault-checks.sh --proof`). It stops forgetting, not lying. The nightly full check stays the net.
