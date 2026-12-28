--!strict
-- faceFront: (issue 4695, Derek 2026-12-25: "sometimes during wash cats get stuck on an angle") the cat in the tub
-- faces the camera at the start of every wash step and for the photo. A cat given up or swapped while he was turned
-- left his turn behind, and the next cat was turned away by it at the end of his scrub and stood like that to the
-- photo. The turn back is now measured from how he stands. He also comes round to the front as the rinse starts. Rules
-- in Shared/FaceFrontRules, read by ScrubController (faceFront). A lightly dirty cat no longer turns away as the camera
-- glides in: his mud is looked for from the close-up's shot (eye). Client only. Off: as before.
return { default = "off" }
