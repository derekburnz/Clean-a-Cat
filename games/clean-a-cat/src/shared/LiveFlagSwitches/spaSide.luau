--!strict
-- spaSide: (issue 4205, Derek 2026-12-23: "put spa level up checklist showing whats needed as a bar along the left
-- side menu of build as its a little too cluttered right now") in the Build window the Spa Level card leaves the
-- stack over the tabs and stands as a bar down the window's left side: the level's picture and name, its "1/3 built"
-- count, then one line per needed build with its picture, name and a tick once it stands. The tabs and rows take the
-- room beside it. A window too narrow or too short for the bar keeps the card (BuildSideRules, UI/BuildSide,
-- UI/BuildWindow; needs tierBar); client only; off by default
return { default = "off" }
