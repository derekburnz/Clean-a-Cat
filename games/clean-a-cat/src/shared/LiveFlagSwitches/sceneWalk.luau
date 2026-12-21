--!strict
-- sceneWalk (issue 3725; Derek, 2026-12-21: "the builder animation when finishing looks a little bit buggy when hes
-- teleporting around to complete build"): in the build finish scene (buildScene) the builder walks between his spots
-- at a walking pace, facing the way he walks, and turns to the build to hammer; a round too long for the scene drops
-- spots. Client: Effects/BuildScene (route, routeAt). Off by default; never on live without the owner's word.
return { default = "off" }
