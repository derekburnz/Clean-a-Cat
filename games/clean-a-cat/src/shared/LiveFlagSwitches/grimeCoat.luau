--!strict
-- grimeCoat (issue 2600, Derek 2026-12-09: "make it so cats show with more dirt as thats one of the main things we
-- show in the ads/game a lot"): every dirty cat wears a grimy mud film on its coat, darkest at the paws and belly and
-- stronger the dirtier it is, in the line, the carrier, held, at a helper's stand and in the tub. The film fades as
-- the cat is washed (each mud patch scrubbed, a helper's bar) and is gone at the clean reveal. Colours only: no mud
-- patch, step, timing or remote changes. Read by client/Effects/GrimeCoat. Go-live: docs/growth/go-live/grimeCoat.md.
return { default = "off" }
