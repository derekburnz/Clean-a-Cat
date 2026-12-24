--!strict
-- spaQuick: the Spa Level 2 build takes 30 seconds, not 5 minutes, and one that was already running ends within 30
-- seconds (issue 4289, Derek 2026-12-24: "make spa level 2 30 seconds"). Price, the pieces it needs and Spa Level 3
-- stay. Needs spaTiers and buildLines (BuildRules.SPA_QUICK_FLAG, shortenQuick, BuildService, BuildWindowController);
-- off by default
return { default = "off" }
