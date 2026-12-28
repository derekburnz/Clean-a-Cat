--!strict
-- crateLineRight: the first crate's pop up tells the truth and keeps off a code's answer (issue 4947). A player with no
-- pets who redeemed a code for 3 Bubble Crates got "You got a crate!" with the Gift Crate they held, over "You got 3
-- Bubble Crates!" in the Shop. Now it says "You got 3 Bubble Crates! Open them in Pets" with that crate's picture, once
-- the Shop is shut, and not at all when a crate was opened by then. CrateLineRules, read by
-- Controllers/CrateController and UI/init. First session. Client only; needs pets and crateMenu.
return { default = "off" }
