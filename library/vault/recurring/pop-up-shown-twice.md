---
name: pop-up-shown-twice
description: One tap brings two pop-ups in a row, or a price button opens a second screen before the buy prompt
tags: [vault, recurring, ui, gameplay]
areas: [ui, gameplay, vfx, animation]
match: ["pops up twice", "shows twice", "popping up twice", "pop up twice", "second pop", "2nd popup", "second screen", "two pops", "one pop up", "prompt right away"]
---
# One tap, two pop-ups

**Area:** ui, gameplay, motion-fx

**Keeps happening:** Two systems each announce the same thing. A claim shows its prize, then the crate or item that was the prize shows "You got ..." again. A roll lands, then a second reveal plays. A price button opens our own card, and only its button opens the Roblox buy prompt.

**Seen:** five asks from Derek in three days. Crate roll "popping up twice after landing" (2026-12-21, issue 3741); Index stamp pop-ups "no need" (2026-12-22, issue 4022); daily Claim "pops up twice its repetitive only needs 1" (2026-12-23, issue 4137); gift landing on a crate "shows twice" (issue 4145); the x2 coins button and the Starter Pack price button opening a card first, "should just prompt you with the buy ... right away", "the 2nd screen should only be if they click info" (issues 4135, 4139). A special visitor's crate (2026-12-24, issue 4281), then every other giver of a crate, found by the asks audit (issue 4364): each fix had named one giver, so the next one came back. Fix the rule for all givers, not the giver he saw. Nightly: PRs 4513 (2026-12-25).

**Check:** Follow one tap to its end in the code: every toast, card and reveal it can start. One claim, landing or grant shows one pop-up; the thing given never announces itself a second time (the giver passes "already shown" to the grant). A button that shows a Robux price goes straight to the Roblox buy prompt; our own card comes only from an info button. News a mark can carry gets a mark, not a pop-up.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** A second pop-up for the same thing reads as a bug and slows every reward.

Back to [checks](../checks.md) · [vault home](../README.md)
