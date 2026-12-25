--!strict
-- crateOneTap (issue 4430): a double tap on Open opens one crate with one roll. A tap waits for the server's answer to
-- the one before it; until then two quick taps opened two crates and two rolls played over each other. Client only.
-- Read by CrateController (ask), which the Crates window and the chance window use, and CrateShelfController (decor).
return { default = "off" }
