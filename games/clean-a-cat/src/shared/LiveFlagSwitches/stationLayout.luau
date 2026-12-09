--!strict
-- stationLayout: (with walkUpStands and townRing; issue 2567, Derek 2026-12-09: "Certain stations are a little too
-- close together ... the bubble is not inside the station for one, and also make it clear what they actually are. Can
-- use writing up top") the town stations get their own room, a ring round each and a name over each: the feedback
-- mailbox and the advent board move to their own spots on the square (TownPropRules.SPREAD, the map's Feedback pin
-- follows), every walk-up ring is centred on its station and circles it (TownPropRules body boxes), every station prop
-- gets an invisible box players bump into, and a short name floats over each station (UI/StationTitle). Server and
-- client; off by default
return { default = "off" }
