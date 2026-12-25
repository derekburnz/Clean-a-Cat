---
name: shelf-pages
description: Crates window side arrows and yellow arrow to the held crate (issue 4290, shelfPages)
---
- Derek 2026-12-24 9:51 AM ET: "issue gift crate goal is hard to see because its on the right maybe make side arrows like the battlepass to click along it with a yellow arrow pointing there inside the menu for this step".
- "Battlepass" side arrows are Catch a Cat Cafe's Cafe Pass (Components/SidePager); Clean a Cat's own CatPass has none (checked 2026-12-24).
- Built: UI/SidePager (reusable for any sideways row), whole cards only, scroll bar gone; the arrow goes crates row, side arrow, Open, also without a Go press. Computer shows 3 cards at once, was 4 and a cut one.
- Canvas px under a UIScale: notes in the two repos disagree on the unit, so the glide steers by the cards' on-screen place instead.
- The UI gate's pictures do not draw Rotation: chevrons show as "=".
- PR 4333. A card beside the arrows is never narrower than the longest crate name needs (CrateShelf leastCard), so an 844 wide phone shows 3 cards, not 4: "Gold Bubble Crate" was cut at 4 (review find; gate scene CrateShelfAll at phonedev, which the --screens pick had left out).
- Gate trap: a scene that leaves a nearly empty Pets window makes WindowSteadyPopPetsTimes fail after it; its close must reset the Card's height and clear FillSpare and FillUsed.
- Not seen in Studio yet (2026-12-24).
