--!strict
-- saveSeenStamp: (issue 2952) every save write while this server holds the save stamps save.lastSeen, so a save taken
-- over by another server or left by a crash counts time away from the last write, not the last join (DataService.load,
-- OnSave). Server only.
return { default = "off" }
