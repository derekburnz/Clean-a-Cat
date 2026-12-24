--!strict
-- doorOpens (issue 4299; Derek, 2026-12-24: "the building animation for cat hotel shows the construction wall being
-- put up for this case it should be taken down and open up door"): the Cat Hotel's finish scene takes the building
-- site at the back door down (tape, planks, pots, ladder, from the top) and then swings the door open, in place of
-- dropping a copy of the closed door and its site in piece by piece, which is what finishEvery did there. The open
-- doorway the server draws is in sight as soon as it stands, so a skip, a respawn or a rejoin ends with it open.
-- Needs buildScene, sceneSure and sceneEach. Client only: Effects/BuildOpen, Effects/BuildScene (playBuild). Off by
-- default.
return { default = "off" }
