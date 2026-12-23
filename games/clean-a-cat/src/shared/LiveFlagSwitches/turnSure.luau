--!strict
-- turnSure: (issue 4019, Derek 2026-12-22: "sometimes zero dirt left on front but is on back but doesnt turn") in the
-- scrub the cat surely turns once no mud the player can see is left on the side in view. The turn is never a turn of
-- nothing (mud left on both hind paws gave one), mud at the water line or rubbed nearly see-through no longer holds
-- him at the front while plain mud is left on another side, mud left alone for four seconds stops holding him, and
-- after four turns that find no mud to get at the rest comes off. With it on the tick owns the scrub turns: the turns
-- on a lift and on a pointer move stand down. Rules in shared/TurnSureRules; read by
-- client/Controllers/ScrubController (cleanTurnTick, sureLook). Off: as before.
-- Go-live: docs/growth/go-live/turnSure.md.
return { default = "off" }
