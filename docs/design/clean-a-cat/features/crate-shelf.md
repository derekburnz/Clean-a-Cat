# Crates window and more crate variety

Issue 2622. Switch `crateShelf` (off by default, client only). Derek's words (2026-12-09):
> make the different crate opening from menu more obvious and make more variety of crates and easy to tell which gives what type of pets / which your opening can check catch a cat cafe repo for ideas on this they have a good system for crates

## What was wrong
The Pets window has one crates row. It shows one picture (the first kind held), the count of every crate held added together and one Open. With a Bubble and a Garden crate held, the row says "2 crates to open" over the Garden picture, and Open always opens the Garden one. Nothing shows what pets a crate gives until its chance list is opened, and a crate kind the player has none of is never seen, so the five kinds read as one crate.

## What Catch a Cat Cafe does well (Market crates tab, `crate-prices.md`, `crate-reel.md`, `golden-fish.md` section 4)
- One card per crate, side by side: picture, name, "Owned: n", the lucky countdown, an Odds button and Open.
- Every crate is themed to a place and holds its own pieces; a golden version of each holds only Epic or better and is earned, never sold.
- A crate not open yet still shows ("Opens at Tier 3"), so the player sees what is coming.
- Odds before every open, the reel lands dead centre and never shows a rarer piece near the stop.
- A Decor Index page per crate shows its pieces as silhouettes until found.

## The Crates window (built in issue 2622)
- The Pets window's crates row (its Open or Look inside) opens the Crates window. Nothing opens it by itself.
- One card per crate in a fixed order: Bubble, Garden, Royal, then Star and Gift while held. Fixed places let a child learn where each crate sits.
- Each card:
  - a band in the crate's own colour with its name (Bubble sky blue, Garden green, Royal gold, Star sunset orange, Gift pink; no purple);
  - the crate's own picture with "x3" held;
  - what its pets do as a picture and two words (coin "More tips", sponge "Faster washes", sparkle "Rarer cats");
  - "Epic+ 12%", the chance of an Epic or better from the same list the roll uses, and the luck counter ("Epic in 4");
  - every pet the crate can give, in its rarity's colour ring, rarest last; a pet not owned yet is a dark shape (like the Index silhouettes);
  - Open for that exact crate, or, with none held, where it comes from (picture and words), or Get more on the Bubble Crate where Robux crates may be bought;
  - a round odds button that opens the crate window on that crate: every pet's chance, and the buy rows beside them (rule 9: odds before any buy).
- A kind with none held shows faded, so the variety on offer is visible.
- The roll that plays on opening says which crate opens: "Opening Garden Crate".
- No price, odds or save change. The server still checks the crate is held and rolls.

## More variety: next steps (not built here)
1. **Golden crates (recommended next).** A gold version of the Bubble, Garden and Royal Crates: the same pets, Epic or better only (Epic 75, Legendary 25, the luck counter's own odds). Earned only, never sold: the 10th check in, CatPass top levels, Cat Index milestones and the 8 hour hotel stay. Needs three gold crate pictures (model area, Blender package) and a gameplay issue (new kinds in `CrateRules`, sources, the shelf shows them while held). No new pets, so it can ship fast.
2. **Snow Crate (Christmas).** A winter crate with about eight new winter pets (scarf, earmuffs, snowflake coats) that do "more bells", earned from the Winter Bells shop and advent, only during the event. Needs eight pet models and portraits (model area, Blender package, Derek's uploads), so it is a decision for Derek because of the event date.
3. **A crate reel per crate.** The roll's strip could use the crate's colour in its band, so the crate is seen while it spins (motion-fx).

Rules for any new crate: odds shown before any open or buy, earned crates never pushed, no timers or near misses, a paid one only through `CrateShopService.readPolicy` (maturity Minimal).
