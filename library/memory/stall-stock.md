---
name: stall-stock
description: Travelling Stall 5 min stock (stallStock, 3576) and held Decor Crates (decorCrates, 3582), PR 3604
---
- Derek 2026-12-19 ~7:41 PM ET: "make the traveling stall menu a stock that resets every 5 minutes and shows items better and more clearly what they do/are for"; "can put crates in them or random decor crates also"; then "make decor crates something you can get and open so its easier to get decor".
- Built in one PR 3604 with two switches: stallStock (6 rows s1..s6: pet crate, Decor Crate, pet, 2 kits, decor; per player counts; "New stock m:ss" countdown; name + "what it does" line per card) and decorCrates (save field decorCrates, OpenDecorCrate remote, Decor Crate card in the Crates window, 1,250 coin refund when all pieces built).
- Coins now buy crates at the stall (CrateRules header changed; decisions.md 2026-12-20). Prices are first guesses: Bubble 3,000, Garden 3,500, Royal 9,000, Decor Crate 2,500. Random rows hidden when PolicyService restricts paid random items.
- Issue 3708 (PR 3711): the Decor Crate card had no odds when the player's pool was empty (all built or none buildable) but decorCrates kept it buyable. Fix: DecorCrateRules.stallOdds gives the card's outcomes, coins 100% when empty and held; gate scene StallDecorAllBuilt.
- Gate traps: the stall card needs each card >= CrateOddsStrip.need()+16 wide or the % chips cut; the ScrollingFrame's 8 px bar eats a column if not counted; on smallphone (667x375, non-dev sizes) the X covers the coin pill unless the scene turns on coinBand (dev and live have it). Fast loop: `node uigate.mjs --sizes <18> --scene StallStock` runs in ~2 min (symlink node_modules in a worktree).
