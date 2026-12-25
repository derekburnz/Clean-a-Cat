---
name: goal-funnel
description: Goals funnel goals_v1, which goal players stop at (issue 4010, switch goalFunnel)
---
- Derek 2026-12-22 5:26 PM ET: "make a funnel that follows the goals to see what goal people stop at".
- goals_v1: step 1 the goal card's first goal shows, then one step per goal done (31 goals). The drop before a step is the players who stopped on that goal. Eighth of Roblox's ten funnels.
- Reads save.guide.at only; GuideService untouched. Only saves still on their first goal start it, so it says nothing about older saves.
- Trap: GoalFunnelRules.spec goes red when a goal in GuideRules is added, removed or moved. Before live has sent goals_v1, edit GoalFunnelRules.STEPS to match; after that, use a new name (goals_v2).
- Spec trap: write require(game:GetService("ReplicatedStorage").Shared.X) in full; a `local Shared` fails the checker.
- Live needs Derek's word. Not yet seen in Creator Hub. How to read it: library/areas/growth/playbooks/funnels.md.
