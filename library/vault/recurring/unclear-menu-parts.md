---
name: unclear-menu-parts
description: A button, number, badge or reward in a window does not say what it is or what it does
tags: [vault, recurring, ui, design]
areas: [ui, design, gameplay]
match: ["not clear", "unclear", "not described well", "what they do", "not sure what", "hard to read", "more clearly", "isnt even clear", "isn't even clear"]
---
# A part of a window does not say what it is

**Area:** ui, design, gameplay

**Keeps happening:** A window ships with buttons that are only an icon or a bare number ("+50", a calendar), rewards with no amount or chance, items with no word on what they are for, or the main thing to tap shown as a plain picture. Derek has to ask what each part means.

**Seen:** Derek 2026-12-16 ("Locked" alone, issue 3308); 2026-12-19 four times: expeditions "some of the reward details are not described well" (issues 3571, 3572), travelling stall "more clearly what they do/are for" (issue 3576), advent "next reward is not clear" (issue 3579), Winter Bells and Snow Globe windows: what Epic and the crate are, "+50" and calendar buttons, the globe not reading as tappable, the odds button and odds list hard to read.

**Check:** Read the window as a new player with the sound off. For each button, number, badge and reward: what is it, and what happens on tap? Each must answer from its picture plus a short word ("+50" becomes a coin picture with "+50 Bells", a calendar becomes "Daily" with a picture). Rewards say what, how many and the chance; a miss says what it pays. The thing that opens the rest of the window is a button with a word. A currency window shows the balance top right. The odds button says Odds.

**Who checks:** Author; Review-QA (fail). The UI design toolkit from the Winter Bells redesign (see `library/_shared/skills.md`) is the method once it lands.

**Why it matters:** The players are young; a window they cannot read is a window they close.

Back to [checks](../checks.md) · [vault home](../README.md)
