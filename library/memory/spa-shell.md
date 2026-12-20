---
name: spa-shell
description: Walk-in spa 16 stud ceiling and outside blend (issues 3607, 3608, PR 3616)
---
- Derek 2026-12-19: ceiling felt low, roof decor flashed into the camera; spa outside seams by hotel and old garden odd; back hedge not needed; front platform should blend into the path.
- PR 3616 (no switch, model change): plot.INSIDE_WALL_H = 16 (small and big plots stay 12). Other modules must read plot.INSIDE_WALL_H, never plot.WALL_H (that is the small plot's outside a layout). themes.CEIL, overheads.BEAM_BOTTOM (OVER_FLOOR = beams - 4), spa_counter.WALL_H follow it. SpotChandelier 16.47 in model and SpaLayout.INSIDE_SPOTS.
- Hotel wing and playroom are now a lower annex (WING_H stays 11.97): no cream parapet, roof slab from the spa wall (RY0 + 0.02), walls/bands/floor reach the ground (hotel.BASE). If a hotel thread raises WING_H, the roof meets the spa wall at 16.
- Walk-in plot: no yard fence, grass only behind the building, lawn banks (wedges) on slab sides and back. Town ring: no hedge behind plots, forecourt is paving_sand and plot-wide, walk runs to the apron, banks on promenade rim and forecourt sides.
- Hotel annex wall look (issue 3619, PR 3624, switch hotelLooks, off): hotel.py puts outer walls, outside bands and roof slab in child models _Wall, _Bands, _Roof (_shell_parts; same parts and collision). SpaOutside.annexIn/dressAnnex dress the hotel in plot.Stations.Hotel from its own pivot (skins, bands, roof with roofLooks), never its walls (inside stays). PR 3616 merged 2026-12-20; 3624 retargeted to main. Not seen in Studio.
- Render method: /tmp scene script with rbx_render placing plot, HotelPlay at SpotGardenDoor, TownRing at (0,0,-150); section view with the left wall cut away shows the ceiling lit. Sheet in shared folder work/3607-spa-shell/.
