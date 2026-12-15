--!strict
-- calmCamera: the wash camera stays calm. A glide into or out of the wash view takes as long as its turn asks (about
-- 200 degrees a second, so the first wash's 137 degrees takes about 0.7 s in place of 0.4; 0.9 s at most), the shot
-- framed again once the cat sits in the tub is steered to instead of cut to (the 7 degree snap at the end), and the
-- claw step's close-up stands a little higher with the claws in the middle of the screen, clear of the progress bar.
-- Issue 3181; read by Spa/WashView (Effects/CalmCamera, Effects/WashCamera). The timing needs washGlide (and
-- washGlideAll for the swing), the claw shot needs stepsFinish. Client only; off by default.
return { default = "off" }
