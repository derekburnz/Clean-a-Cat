---
name: bow-in-pictures
description: Bow missing from washed cats' pictures (issue 4165, bowInPictures, PR 4206): places, design, upload still owed
---
- Derek 2026-12-23 8:44 PM ET, from his phone in a bug run, no picture: "the bow is missing from pictures of cats".
- Places found: the photo's big print (Effects/BigPrint) and the result card's portrait or clean "after" picture, card and strip (UI/Recap, UI/RecapBeforeAfter). All drew the stock clean portrait. Left alone on purpose: the before picture, waiting faces, pick cards, the Index, the small 3D print card (holds no picture).
- Design (thread's pick): not 1,620 new portraits. 15 bow pictures (3 colours by 4 tiers, Golden also with no fan for head piece cats) drawn over the clean portrait by Portraits.wear, placed by BowWornRules from the generated table shared/BowWornPlaces.luau. `ui_renders.py --only bowworn` renders the bows and writes the table (about 45 s; cloud Blender is `uv venv --python 3.13` then `uv pip install bpy==5.2.4 numpy pillow`), then `ui_compose.py`. Run it again after any change to a cat's head, head piece, bow slot or a bow model.
- The wash notes the bow off BowFit's WornBow model (Visit.worn, Recap.worn); the print reads the model. Kitten and no-bow washes draw none. The sparkle mark moves to the top left of the clean picture when a bow shows.
- Switch bowInPictures, off, client only. PR 4206 (merged) is part 1, gate PR 4223 (merged), upload run 51513464346 (15 ids), PR 4254 wires the ids `BowWorn_<Colour><Look>` in PortraitIds.luau and closes 4165. BigPrint.note fetches the worn bow's picture at the bow step so it does not pop in late. Not seen on dev when written: the gate draws no real pictures, so check all 15 load there.
- Known rough spot: on a few cats with big head pieces (Rainbow) the larger bows cover part of an eye once kept inside the tile.
- Check sheets: shared folder work/4165-bow-in-pictures/.
- Traps: cloud specs have no Instance.new (use table stand-ins). The strict checker read `a, b = math.min(a, x), math.max(b, x)` as number?: assign one a line. prepush --screens took about 25 minutes. Background waits cap at 10 minutes a call: wait again.
