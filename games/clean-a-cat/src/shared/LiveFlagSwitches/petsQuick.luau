--!strict
-- petsQuick: (issue 3352, Derek 2026-12-16: "pets menu open is a little laggy") the Pets window keeps its pet tiles between
-- redraws and draws a tile again only when what it shows changed, so opening the window and tapping a pet or Fuse does
-- not rebuild every tile and portrait. Read by UI/PetsWindow. Client only; the look is unchanged.
return { default = "off" }
