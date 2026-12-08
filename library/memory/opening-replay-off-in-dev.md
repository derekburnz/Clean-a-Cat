---
name: opening-replay-off-in-dev
description: openingReplay is off in the dev game's switch store since 2026-12-04 and on in the Studio store; how Derek sees the opening again
metadata:
  type: project
---

The test switch `openingReplay` (the group owner, and everyone in Studio, gets the opening again on every join; Suds is set back to none) was turned off in the dev game's store by Gameplay-Engineer on 2026-12-04 about 19:50 UTC (flags run 47411940165). The Studio store (`CleanACat_Flags_dev`) still has it on, because Sync-Agent uses it to test the opening.

**Why:** with it on, Derek's dev save restarted the box and kitten on top of his open spa at every join, a state no real player has. It put the "1/3 Open the box" tip over menus and toasts, and Sync saw a wash start by itself. It was not Derek's own pick: the coordinator told Gameplay to go with the recommendation under the standing rule "never wait for the owner", and passed it to Derek.

**How to apply:** a Studio run on Derek's save still shows the opening over an open spa; do not file what that mix causes as a player bug without checking on a new save. Derek sees the opening in the dev game with Settings, Reset my game (`resetSave` is on in dev). If he says to turn the replay back on in dev, Gameplay runs the `flags` workflow (target dev, set, `openingReplay`, true). Related: [[studio-switch-store]], [[dev-switches-turn-on-themselves]].
