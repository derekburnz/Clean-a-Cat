# Model traps: the spa plot, tiers, themes and town layers

Read for the spa building, a spa tier, a theme, wall trim, roof layers or the winter town. Add a new trap on the page it fits, and only if a thread would trip on it again.

**The plot and the game share numbers**
- **Moving a set piece moves a gameplay spot.** Change `TUBS_BACK` in `plot.py` and `BIG_SPOTS` in `SpaLayout.luau` in one PR. A rename or pivot change breaks animations: tell the motion-fx issue.
- **A plot's SpotWorker markers are the closed-VIP stand spots** (`SpaLayout.STAND_SPOTS`). Move both together; `SpaLayout.spec` fails when they part ways.
- **The back wall has one doorway, and it lives in one list:** `plot.BACK_DOORS` (issue 3962). The wall, wainscot, outside band, wallpaper (`builds._paper_runs`) and hotel linings (`hotel._wing_shell`) read it.
- Never patch a wall opening with a piece the game lays at run time, because every render, video and empty spa then shows the hole. Check a render or video of a spa for one back door before you send it: `tools/spa_sheet.py --bare` shows the plot alone, `--hotel` the hotel side.
- **A theme is built in the plot's frame, heights from `plot.FLOOR`** (`themes.py`, `xmas.py`, the gingerbread fronts in `spa_counter.py`). Before switch `themeFloor` (issue 2613) the game stood themes half a stud too high, and a same-frame check never showed it. Measure where the game puts a model, not only how it was built.

**Tiers and swapped pieces**
- **A piece that belongs to a spa tier goes in a child Model with the tier in its name** (`_Show_Tier2_...`), in a layer too. Else snow for the tier 2 awning hangs in the air over a tier 1 front.
- **A piece that swaps for part of a plot is its own model** (issue 2579, the wall counter), because two counters in one plot fail every check. Build it in the plot's frame, let the game take the plot's own pieces out by name, and check each state as the game builds it (`tools/counter_wall_check.py`).
- A room end that can be exposed needs the body and the top flush in one plane with no overlap, or the two colours flicker 0.01 apart.

**Fewer parts, same look** (issue 3913)
- Run a panel, frame, window or kick strip right through the body, so one part shows on both faces.
- Lay stripes on one full-width sheet instead of side by side. A rim is a wider disc under the plate, not a ring of blocks. A cone costs three parts; two cylinders read the same.
- A piece on a plot counts six times.
- A piece a layer covers whole goes to ServerStorage while the layer stands (`SpaLayout.WINTER_COVERED`). A front the next tier covers is `_Show_TierOnly<n>_`.

**Trim on a room's walls** (issue 2325)
- Every piece's back goes into the wall at its own depth. Corners are cut so two walls' rails never share a volume. A casing stands 0.02 clear of the opening's jambs and head.
- A spa plot's trim stays within 0.27 of the wall, because `SpaLayout.spec` measures the stands' room from the cap rail.
- Small round wall art is a flat Cylinder disc, never a squashed ball: twelve of those cost 3,000 triangles.
- Room pictures: `tools/spa_sheet.py`. Shape cost: `tools/shape_count.py`.

**Roof, snow and hanging pieces**
- **Roof and front layers read the plot's shapes, not their own numbers** (issue 2797): `plot.roof_numbers`, `plot.roof_slopes`, `plot.ridge_z`, `plot.awnings` and `plot.awning_frame`. After a roof or awning change rebuild `SnowyRoof,StringLights,SpaFrontWinter` with the plots, then run `rbx_zfight.py --only <Layer> --with <Plot>` and `grounded.py --with <Plot> <Layer>`.
- **Snow laid by rule meets planes you did not draw.** Vary thickness, sink and overhang from slab to slab, and keep 0.04 or more proud of what is under (`winter_dress.snow_caps`).
- **A flag or bulb on a sagging cord hangs from the cord's straight pieces,** not from the curve they follow, or it floats (`town_kit.bunting`).
- **No star inside a crescent's arms.** The two together read as a flag. Hang stars under the moon, or use a cloud (issue 4803).
- **A piece on a cone's skin floats or sinks in Roblox** (issue 2460), because a cone exports as two or three plain cylinder bands, each as wide as the cone at its middle (`rbx_export._cyl_parts`). Build the bands yourself (`xmas.big_tree(bands=True)`) and seat each piece on its band's side, its back 0.01 inside the 12 flat sides, clear of the band's ends.
- **Metal gold goes brown inside the spa** (issue 4830). `gold_light`, `gold_mid` and `gold_dark` export as Metal, which mirrors the grey blue room, and the shade under the ceiling turns even plain gold khaki. In the Studio pictures a Neon part shows about three times brighter than its swatch, so a lit gold starts from a deep one. For a new piece build with `palette.GOLD_PLAIN` and set `rbx_export.SWATCH_LOOKS[asset] = palette.LIT_GOLD`: the game gets the lit gold, and the cards stay gold instead of brown (issue 4803). It holds for what a pet wears on the spa floor too.
