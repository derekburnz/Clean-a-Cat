--!strict
-- questTen: the Main Quest is ten short quests that each teach one part of the game, and after the last one the card is
-- gone (issue 4759; docs/design/clean-a-cat/features/main-quest-ten.md; Derek 2026-12-27: "keep the main quest less
-- long"). The list is GuideRules.TEN, on a base of its own; GuideService moves an old save on to it (GuideRules.follow)
-- after any reward that waits is paid, and back to the same quest when this goes off. The goals funnel becomes goals_v4
-- (GoalFunnelRules). No remote and no save field. First session change. Needs guideQuest and spaTiers; right with
-- spaEarly on, or Spa Level 2 and the Cat Hotel are far out of reach.
return { default = "off" }
