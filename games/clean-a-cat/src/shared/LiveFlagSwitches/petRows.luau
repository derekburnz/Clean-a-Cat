--!strict
-- petRows (issue 3895, the bug run of 2026-12-22 on a tablet and a PC: "Big empty gaps on large screens: Pets
-- cards"): on a tablet or a PC each row of pet tiles in the Pets window is as tall as its own tallest pet (its perk
-- lines, and the Fuse button where one of the row can fuse), not as tall as the pet with the most lines in the whole
-- list (UI/PetsWindow, shared/PetRowsRules). A phone keeps its grid of tiles of one height. Off: every tile is as
-- tall as the pet with the most lines, with a blank area under a pet with few.
return { default = "off" }
