--!strict
-- foamWrap: (issue 3336, Derek 2026-12-16: "the foam always missing the same places and looks ugly") the Foam up
-- coat wraps the whole cat instead of the twelve lather areas: puffs of mixed sizes over the body, the head's top,
-- sides and back, the legs and the whole tail, with no fixed bare spots and no puff grid; nothing in front of the
-- face or above the chin line, ears left out (Effects/FoamWrap for the layout, Effects/FoamCoat lays it and works
-- it out over a few frames). Fewer parts than the old coat. Client only; with foamCoat.
return { default = "off" }
