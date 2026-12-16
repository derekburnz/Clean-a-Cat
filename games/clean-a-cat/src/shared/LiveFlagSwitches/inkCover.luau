--!strict
-- inkCover: (issue 3297; Derek on a phone 2026-12-16: "the text overlapping still there", "lots of text around the
-- game a little buggy like look at the I that has two dots") on a device the words' own letters are not always drawn
-- where their inkPlugs copies are, and a second set of light letters shows a few px above or under the words. With
-- this on every plugged word gets one more copy in its outline's colour, not nudged, with a thick outline of its own,
-- under the face: it hides the words' own letters wherever they sit within three quarters of the outline of the
-- copies. The plugs also follow the words' alignment, wrap and line height when a window sets them later. Client
-- only: UI/TextInkPlugs, UI/TextInk, shared/TextInkViewRules. Needs inkPlugs. Off: two plugs and a face, as before.
return { default = "off" }
