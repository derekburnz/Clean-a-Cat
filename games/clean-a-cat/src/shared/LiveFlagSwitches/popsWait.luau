--!strict
-- popsWait: (issue 3193, wash loop polish round 5) a reward popup (a crate, a gift) waits through the recap card, the
-- Next cat walk and the wash and shows once the player stands free, a popup that says "Tap to close" stays until it
-- is tapped, the Favorite ask waits for the first finished wash of the visit, no ask starts during a Next cat fetch,
-- and the finger hint waits again after a finger lifts (PopsWaitRules; UI/init, UI/HUD/ShowHow, AskController,
-- FavouriteAskController). Off: as before.
return { default = "off" }
