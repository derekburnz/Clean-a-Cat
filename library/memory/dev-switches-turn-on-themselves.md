---
name: dev-switches-turn-on-themselves
description: Since PR 1458 (2026-12-01) a new switch goes on in dev by itself on the next automatic publish; threads do not run the flags workflow by hand
metadata:
  type: project
  modified: 2026-12-01T16:54:24.401Z
---

Review-QA told Model-Agent on 2026-12-01: since pull request 1458 merged, a switch that a pull request adds is turned on in dev by itself on the next automatic publish. Only Gameplay runs the flags workflow by hand. Live is unchanged: a switch goes on there only on Derek's own words.

**Why:** several threads were each dispatching flags runs after their own publishes.
**How to apply:** after your pull request publishes, read the publish run's log to confirm your switch went on, and do not dispatch `flags.yml` with `set` yourself. A read only `show` run is still fine. This replaces the older habit "flip your switch on dev in the same hour". See also [[dev-state-ui-gate]].
