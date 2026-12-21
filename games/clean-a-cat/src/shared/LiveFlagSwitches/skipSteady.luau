--!strict
-- skipSteady (issue 3785; Derek, 2026-12-21: "skip button keep stretching and teleporting across screen"): the Event
-- Booth intro's Skip (UI/BellIntroCard) gets fixed sizes measured from its word, so it no longer grows each frame and
-- slides over the card, and the card moves left of Skip (or above it on a narrow screen). Client only; needs
-- bellIntro on to be seen.
return { default = "off" }
