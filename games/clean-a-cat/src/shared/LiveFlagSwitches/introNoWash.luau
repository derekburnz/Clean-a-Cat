--!strict
-- introNoWash (issue 4166): the Event Booth intro (bellIntro) also waits while a wash is held or on its way in
-- (Spa/WashView.wanted) or a scripted shot has the camera, so it never takes the camera to the town's middle over
-- the wash minigame (BellIntroRules.washing; read by Controllers/BellIntroController). Needs bellIntro.
return { default = "off" }
