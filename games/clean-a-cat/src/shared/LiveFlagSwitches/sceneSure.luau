--!strict
-- sceneSure (issue 3944; Derek, 2026-12-22: "finishing builds still puts your camera in walls ... this is supposed to
-- be the satisfying payoff after a long wait"): the build finish scene and the Spa Level scene only use a camera spot
-- after testing it: open room round the camera, nothing filling the screen up close and the build in plain sight
-- (walls, ceiling and decor that rays skip are counted too). A build nothing can frame plays no camera scene.
-- Client: Effects/SceneView (pick), Effects/BuildScene (viewOf, levelShot), Effects/BuildMoment. Checked for every
-- build by tools/cloudcheck/scenecheck. Off by default; never on live without the owner's word.
return { default = "off" }
