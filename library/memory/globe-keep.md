---
name: globe-keep
description: Snow Globe window kept between opens (issue 4287, globeKeep, PR 4334)
---
- GachaWindow drew everything again on every open (626 instances). Switch globeKeep (client, off by default, needs eventClear) keeps each card by a content key, as boothKeep does. Reopen builds 0, leak check cap 690 to 10. The first open in a session still builds once.
- The odds page is hidden, not destroyed. An open or page change starts at the top; a change while open keeps the scroll.
- Gate scene GlobeKeep compares words, place and size with a fresh drawing; that part only proves something at plain profiles (phone, desktop), as dev profiles pin the switch on.
- Tool fault found 2026-12-24 (told the issue 4271 thread): `prepush.sh --screens` can pass having run almost nothing. uigate-pick.mjs reads `uigate.mjs --names` through a pipe cut short by process.exit (371 or 171 of 1,269 scenes). Until fixed, check that your own scene is in its printed list; forcing stdout to blocking with a NODE_OPTIONS --require file gave the whole list.
- State 2026-12-24: PR 4334 merged. Not yet seen on dev by a person. Live is on hold until Derek's word.
