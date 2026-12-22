--!strict
-- printBack (issue 3901): the wash photo prints out of the back of the camera, not its top, face to the player, and the
-- big print pops out from there (PhotoBeatRules.backMiddle; read by Effects/PhotoFx at each photo). Needs washFinal and
-- printTick (the upright print). Client only.
return { default = "off" }
