--!strict
-- stepsFinish: Clip and Brush always finish (issue 3163): the claw close-up frames both front paws in the middle of
-- the screen from outside the cat, a tap near a glowing claw snips it, R2 snips the glowing claw, and brush strokes on
-- a done part count once the parts left are out of reach. Read by ScrubController, Spa/WashView and Spa/BrushParts.
return { default = "off" }
