--!strict
-- washSharp: (issue 2478, Derek on dev 2026-12-09: "the spa/tub area to glow to bright during minigame") while the
-- wash screen's own clean room is up (washScreen), Effects/WashCamera adds no depth of field, and the tub fill light
-- (tubFill) is softer and shorter (WashCamera.FILL_SHARP), so the room reads sharp and a pale cat keeps his colour.
-- Client only, look only.
return { default = "off" }
