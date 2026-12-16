--!strict
-- buildScene (issue 3329; Derek, 2026-12-16): a ready build stands at its spot as a see-through blue ghost of the whole
-- build, and tapping to finish it (or Finish now) holds walking, cuts the camera to the build, and the builder works
-- while the build's own pieces fall into place with dust, thuds and sparkles; then the camera and walking come back.
-- Client: Effects/BuildScene (EffectsController starts it; BuildMoment stands down for a finish it took). Server:
-- BuildService brings a running or ready catalogue build's piece out of the catStash stash. Off by default; never on
-- live without the owner's word.
return { default = "off" }
