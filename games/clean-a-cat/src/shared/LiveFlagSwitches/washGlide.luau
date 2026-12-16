--!strict
-- washGlide: the camera glides into and out of the wash view instead of cutting under the bubble wipe, with a soft
-- veil while the wash room appears, and the room's passes over Workspace spread over the frames of the glide (no
-- hitch on the way in). Issue 3147; read by Spa/WashView and Controllers/WashScreenController (Effects/WashGlide).
-- Needs washScreen. Client only; off by default.
return { default = "off" }
