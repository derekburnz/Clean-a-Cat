--!strict
-- builderGround (issue 3725; Derek, 2026-12-21: "builder floating for some builds", "make sure hes always standing on
-- ground if he can't reach he can just hit the air"): every spot the builder stands on, in his rounds and in the
-- finish scene, is put on the ground under it; a build over something gets no frame of posts. Client:
-- Effects/BuilderRounds (groundAt), Effects/BuildScene. Off by default; never on live without the owner's word.
return { default = "off" }
