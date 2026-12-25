# KERNEL, six prompt patterns (Instagram picture post)

- Creator: the.ai.chapter, six slides: screenshots of a Reddit post in r/PromptEngineering
- URL: https://www.instagram.com/p/Dg-8dPfEwXG/
- Read: 2026-12-25 in Chrome on Derek's PC, view only: caption and all six slides. Issue 4538.
- Trust: low. The numbers (94 percent first try, 340 percent more accuracy, 58 percent fewer tokens) come with no method. The caption gives it another name and other numbers than the post it shows. The advice itself is ordinary and sound.

## Verdict per claim
| Pattern | Verdict | Us |
|---|---|---|
| K, keep it simple: one clear goal | Have it | One issue, one pull request (`library/_templates/issue.md`) |
| E, easy to verify: "if you can't verify success, AI can't deliver it" | **Take**, a small gap | Issues have Done means, but a line may be a wish ("looks better"). The guide now asks that each line can be answered yes or no and names what answers it |
| R, reproducible: exact versions, no "latest" | Have it | Tools pinned in `rokit.toml`, numbers looked up from Config |
| N, narrow: do not ask for code, docs and tests in one go | Half true | One goal, yes. Tests stay with the code here: a fix with no test is our biggest repeat (`library/vault/recurring/fix-did-not-hold.md`) |
| E, explicit: say what not to do | Have it | Out of scope in `library/_templates/task-brief.md` |
| L, logical order: context, task, limits, format | Have it | The issue form's headings |
