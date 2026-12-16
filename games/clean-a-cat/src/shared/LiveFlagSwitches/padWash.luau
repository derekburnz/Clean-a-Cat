--!strict
-- padWash: (issue 3262, from the controller run through 3259) on a gamepad the close-up wash view shows a wash hand:
-- the left stick moves it over the cat, the right trigger or A holds the tool down there, and a small guide shows
-- those two buttons as the player's own controller draws them. Before it a gamepad's point was the middle of the
-- screen with the camera held, so scrub, foam and brush could not be finished. Read by Spa/PadCursor
-- (PadCursorRules), Controllers/ScrubController and Spa/PickTool. Client only. Its go-live line is
-- docs/growth/go-live/padWash.md.
return { default = "off" }
