---
name: starter-plain
description: Starter Pack with no gold sparkle, rays, glow or shine (issue 4190, switch starterPlain)
---
- Derek 2026-12-23 9:16 PM ET (phone, bug run, no picture): "the sparkling gold part around starter pack is just obnoxious and not needed remove it". Issue 4190, switch starterPlain (off by default, client only).
- He did not say which piece, so every one went (my reading):
  - HUD ad (tablet, PC, console; UI/HUD/StarterAd): the 12 gold rays turning behind Midas and the gold glow disc that pulsed (starterPet, issue 1090). Both hidden, nothing moves.
  - Midas picture everywhere (phone offer tile, HUD ad, Starter window card, Shop Featured and Passes cards): ShopStarterPet has four painted sparkles round him. With the switch, Icons.draw swaps it for ShopStarterPetPlain, which is the PetWhole_Midas portrait id already in the game, so no upload.
  - Shop big card (UI/ShopLook hero): the light sweep (ShopMotion.shine) is skipped for the Starter Pack's card only. Other Featured cards keep it.
- Left as is: the gold edge of the "i" and the SAVE tag (not sparkle), Midas's own golden tail fan (part of the model), ShopMotion sway of Shop pictures. The Attention bob with sparkles was already off (starterCard).
- Trap: the UI gate shim draws pictures as grey boxes, so the sparkle swap cannot be seen in gate pictures; rays and glow can (8 fewer pieces at desktop in scene StarterTile). The phone tile caches its drawn picture name, so a live flip shows on the tile after a rejoin.
- 2026-12-24 9:52 AM ET, Derek: "random blank bar below start pack cat". It was the HUD ad's soft shadow, left alone once the glow went. starterPlain now hides it too, no new switch (issue 4294, PR 4315, merged). Gate scene StarterTilePlain guards it. Lesson: when a glow or card goes, check what soft pieces stay behind.
