--!strict
-- tierBar (issue 2601): the next spa tier up leaves the Build window's list and sits in a bar pinned over the tabs:
-- its picture and tier badge, a green progress bar with "built of needed", the pieces' pictures, then its button once
-- every piece stands. Read by UI/BuildWindow with TierBarRules. Off: the tier up stays a row in the list. Go-live
-- line: docs/growth/go-live/tierBar.md.
return { default = "off" }
