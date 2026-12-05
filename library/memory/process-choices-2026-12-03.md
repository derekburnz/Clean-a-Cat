---
name: process-choices-2026-12-03
description: Derek's option B on the twelve process ideas (2026-12-03): shared small PRs, Template line on decisions, idea sessions after launch
metadata:
  type: project
  modified: 2026-12-03T01:26:32.448Z
---

Derek chose option B on all twelve process ideas on 2026-12-03 (relayed by Sync-Agent). The ones that change how threads work:

- Issue 1535: small fixes in the same area may share one pull request (rule 5 wording updated by Sync).
- Issue 1543: every new `docs/decisions.md` entry ends with "Template: yes" or "Template: no" (does it belong in the open source game template).
- Issue 1544: after launch, Design-Agent reads the template's Planning-Agent and Idea Research files and runs idea sessions with Derek in its own thread when he asks. No new thread.
- Derek will open source the template, so anything kept in it must be neutral, not tied to Clean a Cat or Creampuff Games.
- Issues 1537, 1538, 1540 are built (pull requests 1561 and 1562, 2026-12-03). Each dev publish run's summary has a "New in this dev publish" list of the pull requests that landed since the last dev publish, so the coordinator can copy it for Derek. The nightly check and `flags.sh new-show` print which test or split switches are on in dev. A daily claims job (13:41 UTC) comments on claims quiet for a day; drop a finished claim with `claim.sh <issue> <thread> --release`.
- One dev publish can cover two merges: the publish run is tied to main's tip when it starts, so look for the pull request in the run's list, not for a run on its own merge commit.

**Why:** Derek's own pick, to move faster before launch and to keep the template reusable.
**How to apply:** pair same-area fixes in one PR; add the Template line on every new decision; keep template text game-neutral. See [[no-events-before-launch]].
