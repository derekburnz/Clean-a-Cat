--!strict
-- bowInPictures: (issue 4165; Derek, 2026-12-23: "the bow is missing from pictures of cats") a washed cat's pictures
-- show the bow tied on in that wash: the photo's print on the screen (Effects/BigPrint) and the result card's clean
-- picture (UI/Recap, UI/RecapBeforeAfter), drawn over the portrait by UI/Portraits.wear from BowWornRules. Client
-- only, cosmetic. A bow picture with no id yet draws nothing.
return { default = "off" }
