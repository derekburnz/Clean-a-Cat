--!strict
-- viewSteady: the wash camera stays where it rests (Derek on dev, 2026-12-22: "sometimes camera slightly moved to
-- side when clicked"). The claw step's first close-up waits until the cat has finished turning back to the front, so
-- it is taken once and never slid over under the first clicks; the wide shot of a cat is measured once and kept for
-- his whole wash; the way in glides to the last cat's shot, not the empty tub's; and a shot taken again that is the
-- same view does not move the camera. Issue 4011; read by Spa/WashView and ScrubController's clawFrame and clawFollow
-- (Effects/SteadyView). Needs washScreen and calmCamera for the wide shot, stepsFinish for the claw shot. Client
-- only; off by default.
return { default = "off" }
