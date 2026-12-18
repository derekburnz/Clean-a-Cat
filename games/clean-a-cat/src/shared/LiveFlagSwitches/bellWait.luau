--!strict
-- bellWait (issue 3507): the bells "+N" side chip waits until the wash recap card closes, then shows every bell the wash
-- paid (BellWaitRules; read by UI/HUD/BellPill and Controllers/RecapController). Needs hudDeclutter (the chip itself).
return { default = "off" }
