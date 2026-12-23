--!strict
-- petStacks (issue 4053; left open by issue 3895: "a one buff pet in a row with a Legendary still has blank space
-- under it"): on a tablet or a PC every pet tile in the Pets window is as tall as its own pet (its perk lines, and
-- the Fuse button where it can fuse), and the next pet moves up under it, so the tiles stand in columns close
-- together from the top (UI/PetsWindow, shared/PetRowsRules). Needs petRows. A phone keeps its grid of tiles of one
-- height. Off: each row is as tall as its tallest pet, with a blank band under a shorter pet of that row.
return { default = "off" }
