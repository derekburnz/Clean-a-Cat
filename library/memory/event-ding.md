---
name: event-ding
description: Event start notification never sent (issue 4028, eventDing, PR 4042): cause, live step
---
- Cause: eventNotify read only the parked liveEvents list, so nothing was ever queued; live also has no event_next string.
- Fix (PR 4042, merged 2026-12-22, switch eventDing): the message is for the next day event or dated event, one a day, only while it runs. A build, hotel or expedition message keeps its day and the event one moves to the next UTC day. Late messages move on for two days. The ask shows only when such a message can come.
- Dev test needs a second player or device in the game: the sender is any open server, and a lone tester's server closes when they leave. Not tried on dev yet as of 2026-12-22.
- On in dev since 2026-12-22. Live string event_next made 2026-12-22 on Derek's standing OK; its id is in PR 4056. eventDing goes on in live with the first build that holds PR 4056 (the live push thread was told).
- PR 4056 merged 2026-12-22. Issue 4028 stays open only for the two-device dev test; its steps are a comment on issue 4029 (the final PC test run).
