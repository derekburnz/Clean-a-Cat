--!strict
-- fuseCalm: (issue 5339, Derek 2026-12-30: "Don't make pet menu go to the nearest fuse if there's one that has to be
-- fused. Leave it at the top, and also don't extend boxes for fuse.") the Pets list opens at its top and a fuse does
-- not move it, and a pet's card is as tall with a fuse ready as without: Fuse is a gold button with a star and "x3" in
-- the card's top right corner. Drawn by UI/PetsWindow, the list left alone by UI/FuseCheer. No save, remote or price
-- change.
return { default = "off" }
