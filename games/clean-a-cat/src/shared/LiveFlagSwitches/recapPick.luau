--!strict
-- recapPick: (issue 3195, design docs/design/clean-a-cat/features/waiting-cats.md; Derek 2026-12-15: "the fun part of
-- the game is meant to be the most polished frictionless experience") on a customer's recap card the cats waiting
-- behind the front one stand as round faces (dirt level picture, rarity ring and gem) in one pill beside Next cat.
-- Next cat takes the front cat as before; a tap on a face walks the player to that cat with the same RequestTakeCat.
-- Client only: RecapPickRules, UI/Recap, RecapController, CarryController. Needs customerCarry, nextCatCarry,
-- queuePick, counterLine and recapControls. Off: nothing changes.
return { default = "off" }
