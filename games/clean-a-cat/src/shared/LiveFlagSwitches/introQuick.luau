--!strict
-- introQuick: the camera scene that shows the Event Booth in town (bellIntro) is over in 2 seconds, there and back,
-- instead of 4.5 (issue 4578; Derek, 2026-12-25: "make the scene where it shows the town much faster like a quick 2
-- seconds"). When it starts, its words and Skip stay the same. Times: BellIntroRules.times; read by
-- Controllers/BellIntroController as the scene starts. Needs bellIntro.
return { default = "off" }
