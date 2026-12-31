---
name: live-notifications
description: Live notification key and strings (issue 3052): state, switches bellReal and notifyReal
---

- 2026-12-15 6:56 PM ET, Derek "yes to all" in the issue 3052 thread: turn bellReal and notifyReal on in live, and make the live notification key and strings.
- Done that evening with notify-key.yml target live: key installed as the live experience secret; build_done and hotel_ready strings made on live. Their public ids are in NotifyRules (MESSAGE_IDS, HOTEL_MESSAGE_IDS) through PR 3206. away_coins and gift_ready (issue 5299, comeBackReal) were made on dev and live 2026-12-29 (ids in NotifyRules).
- bellReal (PR 3054): pill bell only where the server can send. notifyReal (PR 3206): the same for Suds's notification ask (decided in NotifyAskService) and the old Builds board bell. The event and daily news wording of the ask is never offered under notifyReal; notifyAskTrue gives the honest build ding wording.
- Live servers can send, and show the bell and ask again, only from a live publish that includes PR 3206's commit. Check then: a long build on live shows the bell; an opted in account that leaves gets the build finished message.
- 2026-12-31 (issue 5408): no message had ever gone out on dev or live. Rojo builds the place, and without `HttpService.HttpEnabled` in `default.project.json` every web request failed ("Http requests are not enabled"); the setting in Studio does not last past a publish. `health.yml` with `memory` says whether web requests are allowed.
- notify-key runs share one concurrency group: dispatch one at a time and wait for each.
