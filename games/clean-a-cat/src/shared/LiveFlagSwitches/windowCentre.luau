--!strict
-- windowCentre (issue 2533): with windowFit on, every window sits in the middle of the room under the top bar; a tab of
-- the same group keeps the scale of the one before but no longer its top edge (which held a shorter window low).
-- Read by client/UI/Window.luau. Client only, no remote or save.
return { default = "off" }
