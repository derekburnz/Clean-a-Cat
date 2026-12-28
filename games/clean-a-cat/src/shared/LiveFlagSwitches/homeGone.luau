--!strict
-- homeGone: (issue 4763; Derek 2026-12-27: "remove the teleport back to spa button (the one that pops up when far away
-- from spa)") the Home button at the bottom middle never shows, near or far: not the Teleport Spa or Spa pill
-- (homeFar, teleportSpa), and not the older round house in its place. The map card's own trip home stays, but with
-- hudQuick on no button opens that card, so players walk home. Read by shared/TownMapRules, UI/TownMapCard and
-- Controllers/TownMapController. Client only. Off: the button shows far from the spa, as before.
return { default = "off" }
