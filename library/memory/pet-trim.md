---
name: pet-trim
description: Fewer pet buffs below Legendary (petTrim), Fuse over buffs, +0% (petTileClear)
---
- Derek 2026-12-22 9:36 AM ET: "not every pet has to give like all 5 buffs save that for mainly legendary most pets should only give 1 or 2"; 9:37: "tone down uncommon->epic pets to only be like 2-3 buffs max", "this pet said +0% money which looks bugged". Replaces the "every pet has all four perks" part of rarity-ladder.
- Issue 3873, PR 3950. petTrim (needs rarityLadder): Common tips only, Uncommon tips + 10%, Rare tips + 15%, Epic tips + two at 20%, Legendary unchanged. Which perk each pet keeps is the thread's pick (PerkRules.TRIM_PERKS; a new pet needs a line there).
- Live has rarityLadder on (live 103), so petTrim on live lowers pets players own, Starter Pack's Midas too: Derek's word needed.
- petTileClear: tile height missed the 4 px gap per perk line (Fuse overlap). "+0% tip money" = a Snow pet in the winter event, which gives bells, not tips; now "+20% bells".
- Trap: dev-size gate profiles pin every switch on, so h.flag(x, false) does nothing there; prove a scene fails without the fix on `desktop` or `phone`. The gate's clock stands at 2026-11-01: replace os.time in the scene to run an event.
- Pictures: shared folder work/3873-pet-trim/.
