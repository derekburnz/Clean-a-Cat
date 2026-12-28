--!strict
-- buildInstant: (issue 4733, Derek 2026-12-27: "remove the 2x building pass and construction areas from the game along
-- with the building taking time ... just make it show the build finish scene right away after buying a build ... make
-- everything purchased instant") every build stands finished the moment it is bought: the price is taken as before,
-- then its finish scene plays, one after another when several are bought in a row. No timer, no tap to finish, no
-- builder, no ghost and no building area anywhere; the locked back door is a plain shut door. A build a save still has
-- running or waiting is finished at the next join, with one line and no scenes (BuildRules.allNow, BuildRules.instant,
-- BuildService, StationService, BuildScene). Nothing on screen speaks of a wait either (issue 4734): no bar, Finish button,
-- bell, 2 builders button, ask or message (BuildViewRules, BuildTrackRules, NotifyAskRules, NotifyService); off by default
return { default = "off" }
