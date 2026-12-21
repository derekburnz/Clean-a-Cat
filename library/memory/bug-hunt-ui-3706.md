---
name: bug-hunt-ui-3706
description: UI batch from Derek's Studio bug hunt (issue 3706): 8 switches, what was not reproduced
---
- Issue 3706 (2026-12-21), one PR, 8 off-by-default switches: dryIcon (dryer picture on the dry step), levelEvery (Build pills say Spa Level, bar counts the level's needs not 1/1), sudsFill (Meet Suds card centred, no empty half), petsFill (soft empty paw slots fill the Pets list), starterFit (Was price stacked over Get pack), hintClear (Take hint words avoid every HUD button), likeOneX (pad letter inside the mint button, like card kept under the goal card), leaveOnce (leave screen shows cards or banner, never both).
- Not reproduced: Pets/Looks tab row jump (row X identical at every gated size); gate scene PetsTabsSteady guards it. If Derek sees it again, get a screenshot with size.
- Unverified: Spa Level pill picture (asset ShopBuildSpaTier2 is a spa front with "2"); thumbnails host blocked in the cloud, so the uploaded id was not checked.
- Gate blind spots: HintClear and LeaveOnce scenes pass with the switch off (gate sizes miss Derek's 1180 px leave case and his left menu spot); the rule specs cover those.
