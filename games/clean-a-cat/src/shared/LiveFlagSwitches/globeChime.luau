--!strict
-- globeChime (issue 3630): the Snow Globe opening's sounds (UI/GlobeOpen, cues in GlobeOpenRules.SOUNDS and
-- ITEM_SOUND, all already in client/Audio/Cues): a jingle as the globe shakes, the crate pop as it bursts, a chime per
-- item (higher for a Legendary) and the claim sound on the summary. Only does anything with globeOpen on. Go-live
-- line: docs/growth/go-live/globeChime.md.
return { default = "off" }
