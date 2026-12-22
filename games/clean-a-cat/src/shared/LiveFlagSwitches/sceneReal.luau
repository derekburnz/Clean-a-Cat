--!strict
-- sceneReal (issue 3979, found in Derek's finish scene QA, issue 3944: "this is supposed to be the satisfying payoff
-- after a long wait"): the finish scene of a build the spa draws nothing for plays on the real thing the build
-- changes. A Second, Third or Fourth Tub under spaTidy no longer drops a full size tub that fades away, and no blue
-- ghost of it waits: the builder works at the player's own tub, which sparkles and shows a coin and "+2 a cat" (what
-- a tub build really gives: BuildRules.TUB_HAND_BONUS on every cat washed by hand). Needs buildScene and sceneSure
-- (the camera spot is tested by Effects/SceneView). Client: Effects/BuildScene (subjectOf, subjectShot),
-- Effects/GainPop. Checked by tools/cloudcheck/scenecheck. Off by default; never on live without the owner's word.
return { default = "off" }
