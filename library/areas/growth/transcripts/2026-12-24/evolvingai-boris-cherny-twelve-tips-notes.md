# "The engineer who created Claude Code shared his exact 2027 workflow" (Instagram carousel)

- Creator: evolving.ai, posted 2026-12-24, 15 slides (about 6K likes). The slides are screenshots of a thread by Boris Cherny (@bcherny on X, 2026-12-23), who made Claude Code.
- URL: https://www.instagram.com/p/DhU86UrDHoe/
- Read: 2026-12-24 in Chrome on Derek's PC, signed out, view only: the caption and all 15 slides (cover, intro, tips 1 to 12, a newsletter ad). Issue 4272.
- Trust: opinion from a named staff engineer, passed on by a repost account that sells a newsletter. The thread on X and the two pages it links were not opened, so product claims ("auto mode is free and the default on every plan") are his words, not checked. His setup is a large software team with no usage limit. Ours is one owner, a kids' game and a usage budget, and several commenters make the same point. Each tip is judged on what it fixes for us.

## Its tips against ours
| Tip (our words) | Verdict | Us |
|---|---|---|
| 1. Do most work in Projects with big tasks, a few at a time | Have it | The Claude project, one thread per issue (`AGENTS.md`) |
| 2. Run in the cloud so nothing waits on a laptop | Have it | Threads run in the cloud; only Studio and the browser need the PC (`library/_shared/tools.md`) |
| 3. Auto mode, so nobody clicks yes all day | Have it | Threads already run this way. Permission settings are Derek's, so nothing to change from a thread |
| 4. Give Claude a way to check its own work end to end, as a skill | Have it | `CLAUDE.md` rule 6: `prepush.sh`, the UI gate and screen check, the leak check, skills `studio-test-movement` and `playtest-report` |
| 5. Routines for weekly upkeep (dead code, flaky tests, CI speed, docs) | Half true | We have five (`routine-upkeep`). The half we lack: nobody reads player feedback on a schedule. Issue 4274 |
| 6. Say what you want, do not spell out every step | Half true | True for the goal. Our issues stay detailed on purpose (files, skills, done means) so a thread reads only its own area and review has something to check. No change |
| 7. Connect the tools you use every day | Have it | GitHub, Studio, Blender, Chrome, Buffer (`library/_shared/tools.md`) |
| 8. Keep product, design and security rules in the repo | Have it | The design document, `library/vault/preferences/`, `docs/art/style-guide.md`, `docs/security/remotes.md`, skill `remote-security-checklist` |
| 9. Claude reviews and approves pull requests | Have it | Review-QA on every PR, then auto merge (`library/_shared/rules.md`) |
| 10. Give a number to hit and keep tuning until it is hit | Take | Lag asks keep coming back (menus, CatPass three times) and no number says what fast enough is. The leak check counts what a window builds per open but only fails on growth. Issue 4273 |
| 11. Ask for explainer pages and videos of the code | Skip | Derek does not read code, and each page costs usage. Decision cards already use pictures |
| 12. Ask for the bigger job: all the tests, the whole feedback queue | Half true | Sleep mode and "never stop with work left" already do this. The feedback queue is the part we lack, same as tip 5. Issue 4274 |

## What it means for Clean a Cat
1. Our way of working already matches ten of the twelve tips. Nothing to install and no rule to change.
2. **Feedback has no owner.** `feedback.yml` reads what players sent every morning, but no routine job opens the run. Live has real players since 2026-12-23.
3. **Speed has no number.** "Laggy" comes back because there is no target to hold a change to. The leak check already has the count to cap.
4. The "do not be prescriptive" tip is the one that argues with our setup. We keep detailed issues: they cut reading cost per thread, and the icm review (issue 4075) measured that.

## Follow-ups (filed 2026-12-24)
- Issue 4273 (tools): cap what a window builds per open in the leak check.
- Issue 4274 (tools): read player feedback every day as routine upkeep.
