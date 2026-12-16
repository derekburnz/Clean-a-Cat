--!strict
-- bellIntro (issue 3393; Derek, 2026-12-16): after the opening is done, the first time a save has Winter Bells, a short
-- camera scene shows the Event Booth and its Snow Globe, with a Skip at the bottom right whose bar fills as the scene
-- runs. Once per save (save.bellsIntro). Server: BellService (Player attribute BellIntro, remote BellIntroSeen).
-- Client: BellIntroController, UI/BellIntroCard. Pure rules: BellIntroRules. Needs christmasEvent and eventBooth on.
-- Never on live without the owner's word.
return { default = "off" }
