---
name: studio-switch-store
description: Studio playtests of the dev copy read their own switch store (CleanACat_Flags_dev); it must be kept in step with dev or Studio checks run a different game
metadata:
  type: project
  modified: 2026-12-03T17:47:08.466Z
---

Studio playtests of the dev copy do not read dev's switches. LiveFlagService adds "_dev" to the store name in Studio, so they read CleanACat_Flags_dev in the dev experience. The flags workflow writes it with target `studio`.

On 2026-12-03 that store was 154 switches behind dev. Sync-Agent had been setting LiveFlag attributes by hand in the Play server, and the service's reread each minute put them back one by one, which rebuilt the door line and the counter cats over about 6 seconds every minute. That looked like a game bug and was not one.

Gameplay ran flags with target studio and action new-on (run 47165753914). After it dev and Studio held the same switches. PR 1632 (merged 2026-12-03) makes each automatic dev publish run new-on for the Studio store too, after dev's; publish run 47179085895 was the first to do it.

**Why:** Derek's customer fixes "were only tested in code and did not hold up in the published dev game"; a Studio check with other switches than dev is the same trap.
**How to apply:** before trusting a Studio result, compare the two stores (flags workflow, action show, targets dev and studio). If they differ, Gameplay runs new-on for studio. A rebuild "every minute" in Studio with hand-set switches is this, not a bug. See [[dev-switches-turn-on-themselves]] and [[studio-open-blocks-dev-publish]].
