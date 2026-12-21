--!strict
-- sceneClear (issue 3725; Derek, 2026-12-21: "certain build completions show your camera in wall instead of showing the
-- animation like wood sign"): the build finish scene's camera turns round the build until nothing stands between it
-- and the build, else takes the clearest side pulled in short of the wall. Client: Effects/BuildScene (pickView).
-- Off by default; never on live without the owner's word.
return { default = "off" }
