--!strict
-- petEven (issue 4146; Derek 2026-12-23: "pets are weird size frames when in menu make them all same size of box"):
-- on a tablet or a PC every box of "Your pets" in the Pets window has one size, filled or empty, in level rows, and
-- whole rows share the list's height (UI/PetsWindow, shared/PetEvenRules). Needs petRows; while on it takes the
-- place of petStacks. A phone keeps its grid. Off: tiles of their own heights and stretched empty boxes.
return { default = "off" }
