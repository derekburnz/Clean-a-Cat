---
name: studio-blocks-dev-publish
description: An open Studio window on Clean-a-Cat-Dev (even Play only) makes the automatic dev publish fail with HTTP 409 "server is busy"
metadata:
  type: project
  modified: 2026-12-03T14:55:50.391Z
---

Found 2026-12-03: dev publishes at 14:19, 14:41 and 14:51 UTC failed with Roblox HTTP 409 "Save failed. Server is busy" while Sync-Agent had the dev place open in Studio on the PC (Play only, no save). The 14:31 publish between the two Studio runs went through.

**Why:** a merged fix cannot reach dev while Studio holds the dev place open.
**How to apply:** Sync-Agent keeps Studio on the dev place closed between runs, and tells Gameplay-Engineer before any run longer than about ten minutes so a waiting publish can go first. If a publish fails with 409, check for an open Studio first. See [[dev-switches-turn-on-themselves]].

Also 2026-12-03: Studio playtests read their own switch store, CleanACat_Flags_dev. It had fallen 154 switches behind dev, and its reread every 60 s undid any switch set by hand, which rebuilt the line and the counter cats once a minute. Gameplay synced it (flags run 47165753914) and a tools PR keeps it in step after each dev publish. In Studio Play no switch needs setting by hand to match dev any more. A rebuild on the minute with nothing set by hand would be a real bug: tell Gameplay.
