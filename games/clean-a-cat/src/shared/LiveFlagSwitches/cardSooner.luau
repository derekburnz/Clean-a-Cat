--!strict
-- cardSooner (issue 3901): the wash score card comes 0.3 s sooner after the photo: the print takes 1.1 s in place of
-- photoBeat's 1.4 (PhotoBeatRules.SOONER_SECONDS; read by Effects/PhotoFx at each tap). Needs photoBeat to change
-- anything. Client only.
return { default = "off" }
