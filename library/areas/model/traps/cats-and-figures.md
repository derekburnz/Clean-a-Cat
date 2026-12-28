# Model traps: cats, figures and worn pieces

Read for a cat, a walking figure, a carrier or anything a cat wears. Add a new trap on the page it fits, and only if a thread would trip on it again.

**Cats and figures**
- **A posed cat is not a cat at rest.** A "model looks wrong" report is often code that measured a posed cat (`CatMotion.atRest`). Measure the model files first.
- **Walking figures are flat** (issue 1579): one Model of loose anchored parts with `Piece` attributes, and `Joint<Piece>` Vector3 points on the root. No child Models, welds or motors (`rbx_export.flatten`).
- **Stand a character in a picture on the ground found under it.** Its lowest point is not its pivot, and the ground is not one height. Cast a ray down and put its lowest part there (`stand` in `event_picture.py`, with a foot gap check).
- Look level or a little down at characters. A wide lens from the floor distorts them (Derek, 2026-12-08).
- Outfits go on pets the way `Spa/PetOutfit.luau` does.
- **A sleeping cat on a prop** is `loaf.build_sleep(<cat>)` renamed to the prop's own names, turned and baked in place (`leaderboards._sleeper`). Turn the head family a quarter about the upright through the head's middle, so the face looks at the players. Why: from the side the tipped head reads as blocks.
- **A cat in a carrier rides at the carrier's CatScale, and tall ears and head pieces reach the roof** (issue 3035). 0.55 clears every cat that rides in a roofed carrier; at 0.7, 55 of 109 did not. After a new cat or a carrier change run `python ../../../library/areas/model/tools/carrier_fit.py` from the blender folder.
- **After a partial cat build** run `tools/manifest_cat_rows.py --only <Cat> --render`. It adds the cats' manifest rows and rewrites the gate report. `manifest_row.py` is not for cats. For all 109 tub cats start four runs at once with a quarter of the names each, because one run passes an hour.

**Worn pieces**
- **Sink a worn piece's inner face into the body** (issue 2378). 0.03 clears the flank patches' inner faces. A bag 0.01 off the flank was held by patterned coats and hung loose on the three plain ones. Run `grounded.py` on every coat that wears it, plain ones included.
- **A layer for a finished asset (a winter dress) is built from that asset's exported Part model,** not from its generator's numbers (issue 2365). `winter_dress.read(<Asset>)` gives the parts in the Blender frame, and `gates.SUPPORTS[<Layer>]` puts the asset in the qa scene. In `build_all.py` such a module goes last.
- Check that pair with `rbx_zfight.py --only <Layer> --with <Asset>`, `qa_pairs.py <Layer>` (it adds the support) and `grounded.py --with <Asset> <Layer>`.
- **Draw a picture of a worn thing the way it shows what it is** (issue 2720). Bows drawn from the worn model read as glasses and a bra top. Use `props._tier_bow(face=True)` with the tails hanging, and look at 48 px and as a black silhouette before the gate.
- **A customer in a hat gets no headphones** (issue 4697). `Effects/WaitIdle` measures it: any head piece that is not a ball and comes up 0.24 or more over the head block counts as a hat, so a new hat needs no list. Flat hair stays under 0.2, or that look loses its headphones too.

**Things that grow on a cat stand in the fur, not on a pad** (issue 2627; toadstools on a moss slab read as a backpack)
- Root each stem in the body, sunk 0.07, under spots and mud. Lean each its own way and vary the sizes.
- On the sitting cat grow them out of the back and turn them up.
- A light twin keeps the biggest few, with a `LITE_MIN_BY_CAT` value that keeps their stems, or the caps hang loose.

**A brushed cat's puffs lie on one colour, low, inside the cat's edges** (issue 4125, [pictures](../past-work/puff-lumps-4125/before-after-candyfloss-front.jpg))
- A chest puff half off a bib read as a lump on the belly, and one wider than the tail as a club. `dirt._puff_place` slides, sinks and shrinks each one.
- Look with `tools/furcheck.py` (`MORE=1 ONLY=brushed SAMPLES=16`, three cats a run), which hides the lather coat.
- A moved puff can share a plane with the hidden lather (qa `z-fighting _FluffNN<->_LatherNN`): give that cat `fluff_twist=7`.

**Back and head pieces on a sitting cat** (issue 4395, [back pieces](../past-work/sitting-pieces-4395/back-pieces.jpg), [head pieces](../past-work/sitting-pieces-4395/head-pieces.jpg))
- A back piece's foot reaches into the chest there (`props._into_back`). On the walking body it stands on the back, on the sitting body it hung behind it.
- A disc worth seeing stands out of one face only. A lit disc centred in a thicker one fights on both faces, and the exporter's flicker step may push it out of the back.
- A cone is stacked discs in Roblox, so what hangs on its rim needs a disc of its own ([the cafe parasol](../past-work/sitting-pieces-4395/cafe-parasol.jpg)).
- After a new piece run `grounded.py` on `_Sit`, `_Loaf` and the `_Lite` twins too, and look from the side.
