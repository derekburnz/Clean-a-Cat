--!strict
-- sceneEach (issue 3980, found in Derek's finish scene QA, issue 3944: "this is supposed to be the satisfying payoff
-- after a long wait"): the builds that had no finish scene, because they have no model of their own, get one at the
-- real thing they change. The Cat Hotel: its back door, which opens. A hotel room: the room's bed, or the check-in
-- desk where the hotel has no rooms. The hose (Rinser2) and a tub look that takes time: the player's own tub. The
-- builder works there, it sparkles and a pill shows what the build gives as its Build row does (a picture and
-- digits). Needs buildScene and sceneSure. Client: Effects/BuildScene (eachSubject), Effects/GainPop. Checked by
-- tools/cloudcheck/scenecheck, which fails a build left with no scene. Off by default; never on live without the
-- owner's word.
return { default = "off" }
