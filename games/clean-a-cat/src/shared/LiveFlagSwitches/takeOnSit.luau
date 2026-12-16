--!strict
-- takeOnSit: (issue 3217, round 6 of the wash loop polish) the player can take a counter cat once it is out of its
-- crate and sits, 0.5 s before the crate has faded (CounterRules.takeable; the server's own check in
-- SpaService.onTakeCat via FigureService.counterSettled, and the Take pill, the Next cat fetch and the recap's faces
-- in Controllers/CarryController). Helpers, the counter cards and the line's walks keep the whole wait. Off: as
-- before.
return { default = "off" }
