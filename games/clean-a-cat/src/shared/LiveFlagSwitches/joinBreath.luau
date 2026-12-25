--!strict
-- joinBreath: the join on a slow device (issue 4514, client/Main): the client builds the UI first and lets one frame
-- pass before the other controllers start, so the two long steps are not one freeze. Nothing looks different.
return { default = "off" }
