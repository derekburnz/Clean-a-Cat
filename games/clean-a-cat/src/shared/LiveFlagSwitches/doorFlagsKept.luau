--!strict
-- doorFlagsKept: (issue 2954) a door customer sent back to the line by taking another counter cat keeps the early
-- bonus and heart star flags they had at the door, so take then Drop no longer refreshes them (SpaService
-- takeFromCounter, earlyOf). Server only.
return { default = "off" }
