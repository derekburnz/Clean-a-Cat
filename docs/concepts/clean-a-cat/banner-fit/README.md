# Side wall banners in the walk-in room (issue 3084)

Mint, Peach, Lilac, Disco and Royal were built for the old 36 wide room, so in the 48 wide walk-in room their side
banners, posts and bunting ends hung about 6 studs off the walls. `themes.py` now reads the walls and tie beams from
`plot.inside_layout()` and hangs each banner flat on the wall in the bare bay between the counter's beam and the next
one back (Roblox z 0.35 to 8), its post up into the crown band; the bunting ends reach the crown band.

Drawn from the Part models with `library/areas/model/tools/banner_sheet.py` (walls tinted the look's inside colour):

- `banners-right.jpg`, `banners-left.jpg`: each side wall's bay, after; `-before` from main's models
- `banners-wide.jpg`: both walls from behind the counter, after and before
