---
name: threads-stop-early
description: Threads stop with work left, or the queue goes idle
tags: [vault, recurring, coordinator, all]
areas: [gameplay, ui, animation, vfx, sound, tools, design, growth, model, store-art, qa]
match: ["stopped early", "work left", "idle", "waiting on checks"]
---
# Threads stop with work left, or the queue goes idle

**Area:** coordinator, all

**Keeps happening:** Threads ended waiting on checks or on Derek; the queue sat idle overnight with about 40 open issues; Derek had to say "continue".

**Seen:** Derek 2026-12-05, 2026-12-08 10:24 AM, 2026-12-09 5:15 AM (project instructions and memory `calls-process`). Again 2026-12-27, 11:02 PM (issue 4839). Nightly: PRs 4716 (2026-12-27). Nightly: PRs 4836 (2026-12-28).

**Check:** Before ending a turn: is any planned step left? Do it now. PR open ready for review, issue says where it stands, one end report. Coordinator: on every wake list threads, restart stalled ones and start threads for open issues in free areas.

**Who checks:** Every thread; coordinator.

**Why it matters:** Derek reads only the coordinator chat; a stalled thread looks like silence.

Back to [checks](../checks.md) · [vault home](../README.md)
