---
name: rarity-ladder
description: Legendary pets best, each rarity beats the one below (rarityLadder, 3761) and bestAlways (3773), PR 3772
---
- Derek 2026-12-21 9:43 AM ET: "make legendary pets much better my king pet sucks ... op stats almost always better rarities should have better stats then previous". Cause: Royal and Garden pets (King, Queen, Bloom...) gave ONE power and no tips, so an Epic Dragon (tips + 2 perks) beat a Legendary King; Equip best left King off.
- Switch rarityLadder (off by default): every pet gives tips 10/15/20/30/60% by rarity (power pets too), all four perks at least 0/10/12/20/30%, a Legendary's own perk x2 at least 45%. Caps 60% (hand speed 40% so mud still takes scrubbing), helper pet coins cap 100%. One star Legendary outscores a two star Epic; three star Epic can still beat a one star Legendary ("almost always").
- 2026-12-22: Derek wants fewer buffs below Legendary; switch petTrim narrows the "all four perks" part (pet-trim.md).
- Numbers live in CrateRules (LADDER_*) and PerkRules (LADDER_*); spec RarityLadder.spec proves the ladder. Royal/Garden pets read as tips pets in windows while on (Legendary tiles 5 lines).
- Derek 2026-12-21 9:47 AM ET: Equip best button always says Equip Best, flashes "Best on" 1.5 s on tap (switch bestAlways, PetsWindow only). Batched in the same PR 3772.
- Derek 2026-12-21 10:07 AM ET: You circle shows the player's avatar (switch youFace, issue 3793, same PR). "Hide 2nd pet slot without pass": already hidden (CrateViewRules.slotRows needs the pass); the owner sees it because owner mode counts every pass. Rare below Uncommon/Common (Knight +4% rare only) is fixed by rarityLadder; spec checks every rarity pair at every star.
