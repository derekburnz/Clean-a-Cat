--!strict
-- petsFill: (issue 3706, live bug hunt 2026-12-20: "the Pets tab has a big empty middle") the Pets tab's pet grid starts
-- at the top and the rest of the list's view is laid with soft empty slots, each a faint paw: places for more pets
-- (pictures only, no tap, no scroll). Without it one row of pets sat spread into the middle of a tall list
-- (UI/PetsWindow); client only; off by default
return { default = "off" }
