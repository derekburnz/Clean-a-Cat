---
name: studio-open-blocks-dev-publish
description: An open Studio window on the dev place makes the automatic dev publish fail with HTTP 409 "Server is busy"
metadata:
  type: project
  modified: 2026-12-03T14:55:49.697Z
---

While Roblox Studio has the dev place (Clean-a-Cat-Dev) open, even for a Play only test run, the Open Cloud publish answers HTTP 409 "Save failed. Server is busy and unable to process your upload request", and the publish run goes red. Seen 2026-12-03: three publishes failed (14:19, 14:41, 14:51 UTC), each inside one of Sync-Agent's Studio runs; the one between the runs went through.

**Why:** a merged pull request then does not reach dev, and its new switch is not turned on, though the merge looks done. Derek tests on the published dev game.

**How to apply:** when a publish run fails with 409, ask Sync-Agent (or whoever uses Studio) whether Studio is open on the dev place, have it closed, then start a dev publish by hand (publish.yml, target dev; only Gameplay does). Before saying a change "is on dev", read the publish run's jobs: a green run can be a skipped one. Sync-Agent was asked to keep Studio closed on dev between runs and warn Gameplay before a long run.
