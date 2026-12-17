--!strict
-- builderKit: the builder works at every build's own spot (BuildScene.spotOf), stands still by the board with no
-- hammer swing when a build has no place he can reach, and his toolbox goes where he goes, never left alone by the
-- board (issue 3349). Effects/BuilderRounds reads it, Effects/CustomerMotion honours its idle mark.
return { default = "off" }
