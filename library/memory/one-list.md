---
name: one-list
description: Wash steps only as the side task list (issue 3496, oneList, PR 3515): Derek's call, design, limits
---
- Derek 2026-12-17 6:42 PM ET: "the tasks for minigames should just be a standard side list like I said that does whatever needed like before not mixes of sometimes tasks appearing on top just one consistent way of showing". Second time (12-16 "missing the side bar list"). Vault: wash-loop.md line, checks.md fail line.
- Before: PC showed the list alone (noStepCount), a phone showed pictures alone plus the top word (phoneList), the bow step a small pictures-alone list plus the top word (listStays), the tool tray had ticks.
- Switch oneList (needs washChecklist, kidWords for short phone words): top line hidden while the list shows; phone rows with picture, word, tick (StepList.isPhone, PHONE sizes); bow keeps the same form; current row says the live word (Rinse!, Dry!); tray ticks off.
- Gate: OneList scene file; PhoneListOn, ListStaysBow and StepLineRow stand down where UIGatePin_oneList is set. Gated 18 sizes passed for these scenes.
- Limits: A06 full list reaches the thumbstick picture (as phoneList); bow on big cats may sit near the PC card (bowClear's old reason).
