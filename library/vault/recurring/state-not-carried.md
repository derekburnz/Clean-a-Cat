---
name: state-not-carried
description: A new state field or function never reaches the screen
tags: [vault, recurring, gameplay, ui]
areas: [gameplay, ui]
match: ["never reaches", "not carried", "snapshot", "no caller", "not passed", "payload"]
---
# A new state field or function never reaches the screen

**Area:** gameplay, ui

**Keeps happening:** A field is added on the server but not copied at one hop (snapshot, remote payload, controller, UI), or a new function has no caller. Green checks prove nothing here.

**Seen:** About 30 change requests (e.g. PRs 293, 331, 386, 432, 561, 616, 2263); Review-QA known trap.

**Check:** For each new field: grep its name in each hop (service, rules, snapshot, remote, controller, UI) and list the hits in the PR body. For each new function: grep its callers.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** Saves the round trip of a playtest that shows nothing.

Back to [checks](../checks.md) · [vault home](../README.md)
