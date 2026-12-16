--!strict
-- clipStay (issue 3325; Derek on dev, 2026-12-16: "the clipping tool model for the nails is a little wonky in which
-- direction its facing and only showing briefly when clicked"): the clipper stays in view for the whole claw step. It
-- rests just under the next claw, flat to the screen with its grip toward the bottom of the screen, hops onto the
-- tapped claw, closes its jaws for a moment and moves to the next claw; the pointer no longer moves or hides it.
-- Needs clawSnip and a tool switch (toolOnCat or washTool). Client only. Read by Controllers/ScrubController and
-- Spa/ToolOnCat (Shared.ClipStayRules).
return { default = "off" }
