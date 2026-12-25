--!strict
-- firstSooner: the first customer is at the counter when Suds is washed (issue 4576, Derek 2026-12-25: "make the first
-- customer come to counter much faster"). They set off as Suds goes in the tub, but the walk down the garden path took
-- longer than a quick wash. Until a spa has served its first customer, new customers start on its own pavement and
-- walk in from there (WalkRules.startsNear, FigureService walkInStart). Server only.
return { default = "off" }
