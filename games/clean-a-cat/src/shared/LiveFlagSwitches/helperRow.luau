--!strict
-- helperRow: the three helpers' wash stands stand in one row with the player's wash tub instead of along the back wall
-- (issue 2839). Read by SpaLayout (rowOn, spotIn), so WorkerService, JoArrive and the helpers' walks follow. Needs
-- spaTidy and the Build window (menuOnly, buildWindow) on, else the stands keep their back wall places. Nothing saved
-- changes: old saves' helpers stand in the row on load, and off puts them back.
return { default = "off" }
