--!strict
-- coinsBare (issue 4756, Derek 2026-12-27: "remove the white border bubble around coins its just not needed and ads more
-- bloat to screen"): the coin count at the top right is the coin and its outlined number, with no cream pill and no rim.
-- The number ends where the pill's rim did and the 2x money offer stands beside the coin. Read by HUD/init and
-- HUD/BoostSpot. Needs hudTidy. Client only. Go-live line: docs/growth/go-live/coinsBare.md.
return { default = "off" }
