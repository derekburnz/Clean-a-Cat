---
name: crate-flow
description: Cat crate roll laggy start, double pet pop, sound and rarity effects (issue 3741, crateFlow)
---
- Derek 2026-12-21 9:30 AM ET: "start of cat crate spin is a little laggy"; "add better sound / vfx for cat crate opens and it feels almost repititive with the cat popping up twice after landing on it like 2 seperate animations"; "have better vfx for rarer pets".
- Live path is crateMenu (crate opened from the Pets window): UI/PetRoll plays the strip, then the server's pet notice shows RewardPop's pet card (petCard), which with petReveal replayed a crate shake + burst + pet pop. That replay is the "popping up twice".
- Causes of the laggy start (from code, not measured): 30 cards built in one frame and the clock started before they drew; the old curve (cubic ease-out) starts at top speed (~27 cards/s), so the build hitch jumped cards; pictures still loading as cards rushed by; no sound at all in the crateMenu path (CrateOpened only fires on the old plot path).
- Fix, switch crateFlow (client only, CrateFlowRules): band grows in 0.18 s, clock waits for first pictures (0.35 s max), eases in over 10% of the same 2.4 s, per-frame step capped 1/30 s; crateOpen at start, tapClick tick per card, landing chime by rarity (revealChime, petReveal from Rare, starUp for Legendary); RollBurst in rarity colour with more rays and sparkles; Epic flash in the band, Legendary shake; roll fades into the card; card after a roll uses CrateReveal.wordOnly (no crate, no second pop). Nothing rarity-based before the stop (no near miss).
- PR 3813 merged 2026-12-21 10:41 AM ET (crateFlow also makes a tap skip the first crate: Derek "cant click to skip pet crate opening for first crate").
- Gifts, issue 3810, PR 3818: goalGiftOpen (server; "Find your gift" goal gift opens a real town gift via TownGiftService.openFor, not counted in the daily limit, needs townGifts) and giftLand (town gift roll on CrateFlowRules.at, no off-centre stop and slide back).
- Trap: run StyLua from games/clean-a-cat on named files; running it on tests/ reformats other specs.
