---
name: home-far
description: Spa pill home only when far from the spa (issue 3767, homeFar, PR 3789)
---
- Derek 2026-12-21 9:46 AM ET: "add a spa teleport back button on bottom of screen if player is too far from spa ... disapear when close enough to spa".
- Found: the map's Home button (townMap, issue 2047) already sat at the bottom middle, on in dev and live (flags show 2026-12-21), but as a bare round house with no word, shown from 6 studs outside the plot. So no second button: switch homeFar (needs townMap) turns it into a pill with the house and "Spa", shown past TownMapRules.FAR 30 studs out from the plot box along the floor, kept until inside NEAR 20. Client only; trip is TownTravel "Home" as before.
- Files: TownMapRules (homeGap, farFromHome), TownMapController.away, TownMapCard (HomeSpa pill), gate scene HomeFar.
- Tune FAR/NEAR after Derek's dev walk. Gate SVG draws no pictures, so the house shows as a gap in gate renders.
