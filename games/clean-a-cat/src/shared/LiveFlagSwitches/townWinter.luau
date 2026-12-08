--!strict
-- townWinter: (issue 2232, with townRing and christmasEvent) while Winter Bells runs on the town ring (Workspace
-- ChristmasOn), Model-Agent's snowy town circle CleanACat_Area_TownWinter (snow, lights, the big tree over the
-- fountain) lies over the town at the ring's pivot and the fountain's bubble effects stop; taken away when the event
-- ends or a switch goes off; none on the street (SpaLayout.winterOn, PlotService); server only; no new remote, save
-- field or number; off by default
return { default = "off" }
