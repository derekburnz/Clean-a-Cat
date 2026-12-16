--!strict
-- filthyFilm (issue 3129, Derek 2026-12-15: "also make it look dirtier"): a filthy cat (dirt level 4) wears a much
-- heavier grime film than level 3 (75% at the paws instead of 58%, darker mud, a stronger dust on dark coats). Levels
-- 1 to 3 are unchanged and the film still fades with the mud. Needs grimeCoat on. Read by client/Effects/GrimeCoat.
-- Go-live: docs/growth/go-live/filthyFilm.md.
return { default = "off" }
