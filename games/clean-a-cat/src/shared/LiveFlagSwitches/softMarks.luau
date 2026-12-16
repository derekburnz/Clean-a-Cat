--!strict
-- softMarks (issue 3301; Derek 2026-12-16: "only show the red exclamation marks on gifts around the map if player is
-- outside spa and make them less big and aggressive should be a nice bonus not something needed to go to"): the
-- world "!" over a town gift (Effects/TownGiftFx, TownGiftRules.markerShown) and over a town stand with a reward
-- waiting (UI/ReadyBang, ReadyBangViewRules: the advent board, the Event Booth, the free cat stand) shows only while
-- the player is outside their own spa, and is about half the size, rose red, sways slowly and is seen from less far.
-- Off: both marks as they shipped. Client only; no remote, save or server change.
return { default = "off" }
