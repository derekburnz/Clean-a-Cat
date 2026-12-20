---
name: looks-easy
description: Looks window easier to navigate after Cat-Cafe decor menu (issue 3602, looksEasy, PR 3612)
---
- Derek 2026-12-19 7:52 PM ET: "make the looks menu a little more clear and easy to navigate can look at catch a cat cafe repo (decor part) for ideas". Cat-Cafe repo is public (derekburnz/Cat-Cafe); decor menu is games/cat-cafe/src/client/UI/Screens/DecorShop.luau (chips, "X in use" line, action word per card).
- Built (switch looksEasy, needs looksClear, client only): action pill on every tile (Wear/Use, gold Take off/Remove, locked: CatPass paw or price), status line (worn look picture and name, owned / total), All and Mine chips ("Mine 3"). Rules CosmeticsViewRules.action/filter/status. Thread's picks, not Derek's.
- Short screens (a06, small phone): no room for one more line, so the chips end the tab row, tab pills get tight padding and the gold pill drops its tick. Grid height uses the whole tab's count so a chip tap does not resize the window.
- Traps: StyLua must run from games/clean-a-cat (from src/client/UI it formats wider and CI fails). The gate's offscreen check caught the extra line on phones; it did not catch tabs sticking past the card sides, so the LooksEasy scene checks Tab_/Filter_ buttons stay inside the card. An "All" chip under 44 px: UISizeConstraint MinSize X = s.tab.
- Review-QA round 1 (CHANGES NEEDED): the gate's pillfit counts round ends, so on short screens the pills got 8 px corners, tile width minus 6, smaller words. At phonecomfort (bigger text) the tab row overflowed: closed tabs drop their words, one way only (fitTabRow). Recheck all 18 sizes with `uigate.mjs --gated --scene ...` (about 4 min for 7 scenes); a full local --full UI gate runs over 100 min in the cloud.
- Pictures: shared folder work/3602-looks-easy/.
