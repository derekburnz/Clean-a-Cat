---
name: paw-less
description: Pink paw only for expedition difficulty, pass stars for CatPass points (issue 3777, pawLess, PR 3786)
---
- Derek 2026-12-21 9:52 AM ET (his picture: CatPass info "paw 100"): "stop using this symbol so often other then expidtion difficuilty it doesn't really explain stuff well so change it".
- Built behind switch pawLess: shared/PawLess.luau holds PICKS (place -> Icons name), icon(place), swap(name, place), words() ("pass stars" vs "paws"). Every former "Paw" draw goes through it. Kept paws: expedition difficulty, HiddenMarkRules paw mark, paw print looks. Expedition free crew paw left to PR 3754.
- CatPass points are now "pass stars" with new picture PassStar (hud_icons.py pass_star: mint token, cat ears, gold star). CatPass itself uses CatPassTicket. Picks were the thread's, not Derek's.
- PR 3786 merged 2026-12-21. PassStar gate PR 3816, group upload run 50842264389 = rbxassetid://104163954608639, wired in PR 3825 (merged). Still to do: check it loads on dev (rule 18), then pawLess goes on with the next live push on Derek's word.
- Traps: ScrubController has no top-level local room (233 locals), so PawLess is required inline there. Icons.draw("Profile") draws the local player's own face, never use it for other players. stylua lives at /root/.cache/cleanacat-tools/stylua-2.1.0/stylua after prepush runs once.
