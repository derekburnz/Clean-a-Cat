# "Why am I already at 10% context window use?" (Instagram reel)

- Creator: itisjiwan, 41 s: a cut from Lauren Tan talking live with Matt Palmer (2026-12-09)
- URL: https://www.instagram.com/reel/Dg4IJCdhv81/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption and frames every 1.5 s. Issue 4538.
- Trust: opinion, first hand (she builds such a setup). The way skills load is how Claude Code works for us too.

## Verdict per claim
| Claim (our words) | Verdict | Us |
|---|---|---|
| Every skill's description is put in every chat, so a pile of skills costs everyone, every time | Have it for our own | About 22 skills show a description, the rest are `name-only` (`.claude/settings.json`; `AGENTS.md`). The plugins on Derek's account are not covered: Bright Data alone lists about 25 long descriptions in every thread, and no thread may use it without his OK. Only he can switch it off |
| Useless rules and skills nobody checks waste tokens | Have it | The tidy pass, `library/_tools/readcost.py`, `skills.py` |
| Move what you can up into checks a script runs, which cost no tokens | Have it, went one further | The vault rule "Script first" (issue 4236). Issue 4538 moves two more from a reader to a script |
