--!strict
-- shelfShow (issue 3722): the Crates window never opens blank. Replaces shelfReady's body cover (which showed on every
-- open, as the shelf was rebuilt each time): the cards are kept between opens and rebuilt only when the crates or the
-- screen change, and a picture still coming down on open fades in by itself (0.6 s at most) while the cards show at
-- once. Client only (UI/CrateShelf). shelfReady's preload while the Pets window is open still runs.
return { default = "off" }
