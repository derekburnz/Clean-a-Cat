# Town map reference from Catch a Cat Cafe (issue 1768)

Source: Derek's own game, repo derekburnz/Cat-Cafe, read on 2026-12-06: `docs/design/cat-cafe/world-and-feel.md`, `gdd.md`, and the generators `square.py`, `welcomearch.py`, `thanksboard.py`, `townbuildings.py` and `wildbackdrop.py` under `assets/cat-cafe/blender/`, with triangle counts from its `exports/manifest.json`.

## What Cat Cafe has

- 8 plots on one street, four facing four, with a Town Square in the middle. The square is 120 by 140 studs with a cross of open paving that nothing stands on. It was widened three times because boards and stalls blocked each other, so start wide.
- A welcome arch at each street end (5,562 triangles each) with a garden bed behind it, so the street ends in a garden and not at a hedge.
- Empty plots are never grey boxes: the same shop shell with shutters half down, a hanging "For Rent" sign, boxes and a broom by the door and a sleeping cat on the step (4,300 triangles a plot). When a player joins, the shutters roll up.
- Square props: fountain (5,296), paving (4,160), sign arch (2,240), lamps (556 each), garden beds (740 to 2,012), thank you board (2,732), feedback stand (2,584), stalls and carts (3,400 to 9,090 each).
- A town backdrop of hills and houses (23,718) so no player sees empty space past the walls.

## What Clean a Cat has today

- Six spa plots side by side on one side of a road, with pastel houses across it: `CleanACat_Area_Street` 6,548 triangles, `StreetBig` 8,012, `StreetWide` 17,468, and the backdrop about 19,300 to 20,100.
- Already taken from Cat Cafe in our own look: the waiting sign for an empty spa (1773), the feedback stand (1766) and the ideas board (1767).
- The street's worst view is at about 177,000 of 200,000 triangles on a phone (1490), so about 23,000 are free.

## What to take, with cost

| Pick | Piece | Why | Triangles in our look | Needs |
|---|---|---|---|---|
| 1 | Garden bed and low arch at each street end | The street stops at a hedge today. Cheap and it frames the town. | about 1,500 each, blocks and few rounds | Model only, placed by the street model |
| 2 | Small square between the middle spas: paving, a bubble fountain, two benches, four lamps | A meeting place and a home for the ideas board and feedback stand, which stand on the pavement now. | about 5,000 | Street layout change: Gameplay moves the plot slots apart in SpaLayout |
| 3 | Dressed empty spa: curtains drawn, a mat and a sleeping cat on the step | Goes with the waiting sign so an empty spa reads as closed, not broken. | about 800 a plot | Gameplay shows it while a plot has no owner |
| 4 | Spas facing each other across the street, four and four | The look in Derek's screenshot. The biggest change: both rows draw at once, so the worst view about doubles the plot cost, and customer paths, the camera and SpaLayout all change. | over budget unless the far houses go | Design and Gameplay first, then a new street model |

My recommendation while Derek is away: do picks 1 and 3 now (small, model only, inside the budget), plan pick 2 with Gameplay, and hold pick 4 for Derek because it replaces the map. Nothing here is built yet. Anything built ships behind a switch, off by default.

Player count: Cat Cafe servers hold 8. Ours has six plot slots. Going to 8 is a store setting and a layout change, so it is Derek's and Gameplay's call.
