---
name: wear-slots
description: One look per slot (issue 3768, wearSlots, PR 3827): spa decor slots, pets' neck slot, traps
---
- Derek 2026-12-21: wallpaper took off the counter look; "multiple cat accessories if not the same type shouldn't force to turn the others off".
- Built (switch wearSlots, PR 3827): catPass.wear keys per slot: theme (walls), themeCounter, themeLights, themeRoof, themeHoliday (PassWearRules.THEME_GROUP, same groups as CosmeticsViewRules.DECOR_GROUP in PR 3826; keep both in step), outfit (head) and outfitNeck (NECK_PIECES: every Wear Neck or Chest outfit). One theme model per slot, all named PassTheme, attribute PassThemeSlot. Neck on Player attribute PetNeck, drawn as OutfitNeck.
- Take-off asks name the slot: "none_counter", "none_neck" (offAsk/offSlot); a switch-off server reads them as none.
- Old saves: the one look is read in its slot (wornIn) and moved there on the next pick (settle). No SaveSchema change.
- Model Wear facts (assets rbx): GoldChain and PearlCollar are Neck, only Bandana and BellCollar are Chest.
- Open: Studio check that theme models standing together (a wall look's _Decor with tree, wreath, lights) don't overlap.
- Trap: stylua over tests/ reformats other people's specs; run it on your own files only.
