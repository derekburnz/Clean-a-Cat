--!strict
-- bellsNewDay: (issue 2959) the Winter Bells loop redraws every player's gift mark, day bar and present mark when the
-- UTC day changes, so a player online across 7 PM ET sees today's gift (BellService). Server only.
return { default = "off" }
