--!strict
-- padGaps (issue 3707, from the live bug hunt in Studio's Controller Emulator): the last controller gaps. The big
-- reward pop ("Prism left you a crate!") closes with A or B and A no longer presses the button behind it
-- (UI/RewardPop); the wash recap's X wears B's picture and B closes the card (UI/Recap); the wash hand's guide comes
-- back on every wash step with the word the step needs ("Press" for the claws, the bow and the photo, "Hold" for the
-- rest), the hand glides onto the next claw as the claw step starts and after each clip, and no stale selection ring
-- is left on the HUD (Give up) when the hand shows (Spa/PadCursor); the show-how tip comes back after its wait on a
-- controller too, with the bow's drag to the cat (UI/HUD/ShowHow). Client only. Its go-live line is
-- docs/growth/go-live/padGaps.md.
return { default = "off" }
